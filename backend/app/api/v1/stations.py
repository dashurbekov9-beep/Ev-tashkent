import math
from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy.orm import Session
from app.core.app_settings import get_app_settings
from app.core.database import get_db
from app.models import (
    Connector,
    PaymentMethod,
    Station,
    StationConnector,
    StationHour,
    StationOperator,
    StationPaymentMethod,
    StationPrice,
    StationStatusUpdate,
)

router = APIRouter(prefix="/api/v1/stations", tags=["Stations (Public)"])


def _haversine_km(lat1: float, lon1: float, lat2: float, lon2: float) -> float:
    r = 6371.0
    p1, p2 = math.radians(lat1), math.radians(lat2)
    dp = math.radians(lat2 - lat1)
    dl = math.radians(lon2 - lon1)
    a = math.sin(dp / 2) ** 2 + math.cos(p1) * math.cos(p2) * math.sin(dl / 2) ** 2
    return 2 * r * math.atan2(math.sqrt(a), math.sqrt(1 - a))


def _serialize_station(db: Session, station: Station) -> dict:
    operator = (
        db.query(StationOperator).filter(StationOperator.id == station.operator_id).first()
        if station.operator_id
        else None
    )
    conns = (
        db.query(StationConnector, Connector)
        .join(Connector, StationConnector.connector_id == Connector.id)
        .filter(StationConnector.station_id == station.id)
        .all()
    )
    prices = db.query(StationPrice).filter(StationPrice.station_id == station.id).all()
    payments = (
        db.query(StationPaymentMethod, PaymentMethod)
        .join(PaymentMethod, StationPaymentMethod.payment_method_id == PaymentMethod.id)
        .filter(StationPaymentMethod.station_id == station.id)
        .all()
    )
    hours = db.query(StationHour).filter(StationHour.station_id == station.id).first()
    latest_status = (
        db.query(StationStatusUpdate)
        .filter(StationStatusUpdate.station_id == station.id)
        .order_by(StationStatusUpdate.reported_at.desc())
        .first()
    )

    return {
        "id": station.id,
        "name": station.name,
        "operator": operator.name if operator else "Unknown",
        "address": station.address,
        "latitude": station.latitude,
        "longitude": station.longitude,
        "phone": station.phone,
        "website": station.website,
        "description": station.description,
        "source": station.source,
        "verification_status": station.verification_status,
        "last_verified_at": station.last_verified_at,
        "updated_at": station.updated_at,
        "opening_hours": hours.schedule_text if hours else "Unknown",
        "availability": {
            "status": latest_status.status if latest_status else "unknown",
            "is_live_feed": latest_status.is_live_feed if latest_status else False,
            "reported_at": latest_status.reported_at if latest_status else None,
        },
        "connectors": [
            {
                "code": c.code,
                "name": c.display_name,
                "current_type": sc.current_type,
                "power_kw": sc.power_kw,
                "quantity": sc.quantity,
                "available_count": sc.available_count,
            }
            for sc, c in conns
        ],
        "prices": [
            {
                "current_type": p.current_type,
                "price_per_kwh_uzs": p.price_per_kwh_uzs,
                "min_fee_uzs": p.min_fee_uzs,
                "parking_fee_uzs": p.parking_fee_uzs,
                "idle_fee_uzs": p.idle_fee_uzs,
                "notes": p.notes,
            }
            for p in prices
        ],
        "payment_methods": [
            {
                "code": pm.code,
                "name": pm.display_name,
                "instructions": spm.instructions,
            }
            for spm, pm in payments
        ],
    }


@router.get("/config")
def get_public_config():
    return get_app_settings()


@router.get("")
def list_stations(
    q: str | None = None,
    connector: str | None = None,
    current_type: str | None = None,
    skip: int = Query(default=0, ge=0),
    limit: int = Query(default=50, ge=1, le=100),
    db: Session = Depends(get_db),
):
    query = db.query(Station).filter(Station.deleted_at.is_(None))
    if q:
        pattern = f"%{q.strip()}%"
        query = query.filter(Station.name.ilike(pattern) | Station.address.ilike(pattern))
    if connector or current_type:
        query = query.join(StationConnector, StationConnector.station_id == Station.id)
        if connector:
            query = query.join(Connector, StationConnector.connector_id == Connector.id).filter(
                Connector.display_name.ilike(connector) | Connector.code.ilike(connector)
            )
        if current_type:
            query = query.filter(StationConnector.current_type == current_type.upper())

    stations = query.distinct().offset(skip).limit(limit).all()
    return {"items": [_serialize_station(db, s) for s in stations], "count": len(stations)}


@router.get("/nearby")
def nearby_stations(
    lat: float,
    lng: float,
    radius_km: float = Query(default=10.0, ge=0.5, le=100.0),
    db: Session = Depends(get_db),
):
    stations = db.query(Station).filter(Station.deleted_at.is_(None)).all()
    results = []
    for s in stations:
        dist = _haversine_km(lat, lng, s.latitude, s.longitude)
        if dist <= radius_km:
            data = _serialize_station(db, s)
            data["distance_km"] = round(dist, 2)
            results.append(data)
    results.sort(key=lambda x: x["distance_km"])
    return {"items": results, "count": len(results)}


@router.get("/{station_id}")
def get_station(station_id: int, db: Session = Depends(get_db)):
    station = db.query(Station).filter(Station.id == station_id, Station.deleted_at.is_(None)).first()
    if not station:
        raise HTTPException(status_code=404, detail="Station not found")
    return _serialize_station(db, station)
