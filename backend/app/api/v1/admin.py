from datetime import date, datetime, timedelta, timezone
import jwt
from fastapi import APIRouter, Depends, HTTPException, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from pydantic import BaseModel, Field
from sqlalchemy import func
from sqlalchemy.orm import Session
from app.core.app_settings import get_app_settings, update_app_settings
from app.core.config import settings
from app.core.database import get_db
from app.core.security import verify_password
from app.models import (
    AdminRole,
    AdminUser,
    AnalyticsActivity,
    AuditLog,
    Connector,
    Report,
    Station,
    StationConnector,
    StationHour,
    StationPrice,
    User,
)

router = APIRouter(prefix="/api/v1/admin", tags=["Admin"])
admin_bearer = HTTPBearer(auto_error=False)


class AdminLoginIn(BaseModel):
    email: str
    password: str


class AdminStationCreateIn(BaseModel):
    name: str = Field(max_length=160)
    address: str = Field(max_length=255)
    latitude: float
    longitude: float
    source: str = Field(default="Official operator website", max_length=120)
    verification_status: str = Field(default="verified", pattern="^(verified|not_verified)$")
    description: str | None = None
    connector_code: str | None = None
    current_type: str | None = None
    power_kw: float | None = None
    opening_hours: str | None = None
    ac_price_uzs: int | None = None
    dc_price_uzs: int | None = None


class AdminStationUpdateIn(BaseModel):
    name: str | None = Field(default=None, max_length=160)
    address: str | None = Field(default=None, max_length=255)
    latitude: float | None = None
    longitude: float | None = None
    source: str | None = Field(default=None, max_length=120)
    connector_code: str | None = None
    current_type: str | None = None
    power_kw: float | None = None
    opening_hours: str | None = None
    ac_price_uzs: int | None = None
    dc_price_uzs: int | None = None


class AdminSettingsIn(BaseModel):
    show_extra_station_details: bool


class ReportStatusIn(BaseModel):
    status: str = Field(pattern="^(open|in_review|resolved|rejected)$")


def get_current_admin(
    credentials: HTTPAuthorizationCredentials | None = Depends(admin_bearer),
    db: Session = Depends(get_db),
) -> tuple[AdminUser, str]:
    if not credentials:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Admin authentication required")
    try:
        payload = jwt.decode(
            credentials.credentials,
            settings.jwt_secret_key,
            algorithms=[settings.jwt_algorithm],
        )
        if not payload.get("is_admin"):
            raise ValueError("Not an admin token")
        admin_id = int(payload["sub"])
    except Exception:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Invalid admin token")

    row = (
        db.query(AdminUser, AdminRole)
        .join(AdminRole, AdminUser.role_id == AdminRole.id)
        .filter(AdminUser.id == admin_id, AdminUser.is_active.is_(True))
        .first()
    )
    if not row:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Admin not found")
    return row[0], row[1].name


def _log_action(db: Session, admin_id: int, action: str, target_type: str, target_id: str, details: str | None = None):
    db.add(
        AuditLog(
            admin_user_id=admin_id,
            action=action,
            target_type=target_type,
            target_id=target_id,
            details=details,
        )
    )


def _upsert_station_extras(
    db: Session,
    station_id: int,
    connector_code: str | None,
    current_type: str | None,
    power_kw: float | None,
    opening_hours: str | None,
    ac_price_uzs: int | None,
    dc_price_uzs: int | None,
):
    if connector_code:
        raw_code = connector_code.strip()
        norm_code = raw_code.lower().replace(" ", "_")
        conn = (
            db.query(Connector)
            .filter((Connector.code.ilike(norm_code)) | (Connector.code.ilike(raw_code)))
            .first()
        )
        if not conn:
            conn = Connector(
                code=norm_code,
                display_name=raw_code,
            )
            db.add(conn)
            db.flush()
        db.query(StationConnector).filter(StationConnector.station_id == station_id).delete()
        db.add(
            StationConnector(
                station_id=station_id,
                connector_id=conn.id,
                current_type=(current_type or "DC").upper(),
                power_kw=power_kw,
                quantity=1,
            )
        )

    if opening_hours is not None and opening_hours.strip():
        hr = db.query(StationHour).filter(StationHour.station_id == station_id).first()
        if hr:
            hr.schedule_text = opening_hours.strip()
        else:
            db.add(StationHour(station_id=station_id, schedule_text=opening_hours.strip()))

    if ac_price_uzs is not None or dc_price_uzs is not None:
        for curr, val in (("AC", ac_price_uzs), ("DC", dc_price_uzs)):
            if val is None:
                continue
            pr = (
                db.query(StationPrice)
                .filter(StationPrice.station_id == station_id, StationPrice.current_type == curr)
                .first()
            )
            if pr:
                pr.price_per_kwh_uzs = val
            else:
                db.add(StationPrice(station_id=station_id, current_type=curr, price_per_kwh_uzs=val))


@router.post("/login")
def admin_login(body: AdminLoginIn, db: Session = Depends(get_db)):
    email = body.email.strip().lower()
    row = (
        db.query(AdminUser, AdminRole)
        .join(AdminRole, AdminUser.role_id == AdminRole.id)
        .filter(AdminUser.email == email, AdminUser.is_active.is_(True))
        .first()
    )
    if not row or not verify_password(body.password, row[0].password_hash):
        raise HTTPException(status_code=401, detail="Invalid admin credentials")

    admin, role = row
    expire = datetime.now(timezone.utc) + timedelta(minutes=settings.access_token_expire_minutes)
    token = jwt.encode(
        {"sub": str(admin.id), "is_admin": True, "role": role.name, "exp": expire},
        settings.jwt_secret_key,
        algorithm=settings.jwt_algorithm,
    )
    return {"access_token": token, "token_type": "bearer", "role": role.name}


@router.get("/settings")
def read_settings(admin_ctx: tuple[AdminUser, str] = Depends(get_current_admin)):
    return get_app_settings()


@router.put("/settings")
def write_settings(
    body: AdminSettingsIn,
    admin_ctx: tuple[AdminUser, str] = Depends(get_current_admin),
    db: Session = Depends(get_db),
):
    admin, role = admin_ctx
    if role not in ("super_admin", "admin"):
        raise HTTPException(status_code=403, detail="Insufficient role permissions")
    updated = update_app_settings(body.show_extra_station_details)
    _log_action(db, admin.id, "update_settings", "app_settings", "global", str(updated))
    db.commit()
    return updated


@router.get("/analytics")
def get_analytics(
    admin_ctx: tuple[AdminUser, str] = Depends(get_current_admin),
    db: Session = Depends(get_db),
):
    today = date.today()
    dau = (
        db.query(func.count(func.distinct(AnalyticsActivity.user_id)))
        .filter(AnalyticsActivity.activity_date == today)
        .scalar()
        or 0
    )
    mau = (
        db.query(func.count(func.distinct(AnalyticsActivity.user_id)))
        .filter(AnalyticsActivity.activity_date >= today - timedelta(days=30))
        .scalar()
        or 0
    )
    yau = (
        db.query(func.count(func.distinct(AnalyticsActivity.user_id)))
        .filter(AnalyticsActivity.activity_date >= today - timedelta(days=365))
        .scalar()
        or 0
    )
    total_registered_users = (
        db.query(func.count(User.id)).filter(User.deleted_at.is_(None)).scalar() or 0
    )
    return {
        "dau": dau,
        "mau": mau,
        "yau": yau,
        "total_registered_users": total_registered_users,
    }


@router.get("/users")
def list_users(
    admin_ctx: tuple[AdminUser, str] = Depends(get_current_admin),
    db: Session = Depends(get_db),
):
    users = (
        db.query(User)
        .filter(User.deleted_at.is_(None))
        .order_by(User.created_at.desc())
        .limit(100)
        .all()
    )
    return [
        {
            "id": u.id,
            "email": u.email,
            "full_name": u.full_name,
            "preferred_language": u.preferred_language,
            "is_active": u.is_active,
            "created_at": u.created_at,
        }
        for u in users
    ]


@router.get("/activity")
def list_activity(
    admin_ctx: tuple[AdminUser, str] = Depends(get_current_admin),
    db: Session = Depends(get_db),
):
    logs = db.query(AuditLog).order_by(AuditLog.created_at.desc()).limit(30).all()
    return [
        {
            "id": l.id,
            "action": l.action,
            "target_type": l.target_type,
            "target_id": l.target_id,
            "details": l.details,
            "created_at": l.created_at,
        }
        for l in logs
    ]


@router.post("/stations", status_code=status.HTTP_201_CREATED)
def create_station(
    body: AdminStationCreateIn,
    admin_ctx: tuple[AdminUser, str] = Depends(get_current_admin),
    db: Session = Depends(get_db),
):
    admin, role = admin_ctx
    if role not in ("super_admin", "admin"):
        raise HTTPException(status_code=403, detail="Insufficient role permissions")

    station = Station(
        name=body.name,
        address=body.address,
        latitude=body.latitude,
        longitude=body.longitude,
        source=body.source,
        verification_status=body.verification_status,
        description=body.description,
        verified_by_admin_id=admin.id,
        last_verified_at=datetime.now(timezone.utc) if body.verification_status == "verified" else None,
    )
    db.add(station)
    db.flush()

    _upsert_station_extras(
        db,
        station.id,
        body.connector_code,
        body.current_type,
        body.power_kw,
        body.opening_hours,
        body.ac_price_uzs,
        body.dc_price_uzs,
    )

    _log_action(db, admin.id, "create_station", "station", str(station.id), station.name)
    db.commit()
    db.refresh(station)
    return station


@router.patch("/stations/{station_id}")
def update_station(
    station_id: int,
    body: AdminStationUpdateIn,
    admin_ctx: tuple[AdminUser, str] = Depends(get_current_admin),
    db: Session = Depends(get_db),
):
    admin, role = admin_ctx
    if role not in ("super_admin", "admin"):
        raise HTTPException(status_code=403, detail="Insufficient role permissions")

    station = db.query(Station).filter(Station.id == station_id, Station.deleted_at.is_(None)).first()
    if not station:
        raise HTTPException(status_code=404, detail="Station not found")

    if body.name is not None:
        station.name = body.name
    if body.address is not None:
        station.address = body.address
    if body.latitude is not None:
        station.latitude = body.latitude
    if body.longitude is not None:
        station.longitude = body.longitude
    if body.source is not None:
        station.source = body.source

    _upsert_station_extras(
        db,
        station.id,
        body.connector_code,
        body.current_type,
        body.power_kw,
        body.opening_hours,
        body.ac_price_uzs,
        body.dc_price_uzs,
    )

    _log_action(db, admin.id, "update_station", "station", str(station.id), station.name)
    db.commit()
    db.refresh(station)
    return station


@router.delete("/stations/{station_id}")
def delete_station(
    station_id: int,
    admin_ctx: tuple[AdminUser, str] = Depends(get_current_admin),
    db: Session = Depends(get_db),
):
    admin, role = admin_ctx
    if role not in ("super_admin", "admin"):
        raise HTTPException(status_code=403, detail="Insufficient role permissions")

    station = db.query(Station).filter(Station.id == station_id, Station.deleted_at.is_(None)).first()
    if not station:
        raise HTTPException(status_code=404, detail="Station not found")

    station.deleted_at = datetime.now(timezone.utc)
    _log_action(db, admin.id, "delete_station", "station", str(station.id), station.name)
    db.commit()
    return {"status": "deleted"}


@router.get("/reports")
def list_reports(
    admin_ctx: tuple[AdminUser, str] = Depends(get_current_admin),
    db: Session = Depends(get_db),
):
    return db.query(Report).order_by(Report.created_at.desc()).limit(100).all()


@router.patch("/reports/{report_id}")
def update_report_status(
    report_id: int,
    body: ReportStatusIn,
admin_ctx: tuple[AdminUser, str] = Depends(get_current_admin),
    db: Session = Depends(get_db),
):
    admin, _ = admin_ctx
    report = db.query(Report).filter(Report.id == report_id).first()
    if not report:
        raise HTTPException(status_code=404, detail="Report not found")
    report.status = body.status
    _log_action(db, admin.id, "update_report", "report", str(report.id), "status=" + body.status)
    db.commit()
    return report
