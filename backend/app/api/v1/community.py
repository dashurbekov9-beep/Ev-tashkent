from fastapi import APIRouter, Depends, HTTPException, status
from pydantic import BaseModel, Field
from sqlalchemy.orm import Session
from app.core.database import get_db
from app.core.security import get_current_user
from app.models import Favorite, Report, Review, Station, User, Vehicle, VehicleSpec

router = APIRouter(prefix="/api/v1", tags=["Vehicles & Community"])


class VehicleIn(BaseModel):
    brand: str = Field(max_length=80)
    model: str = Field(max_length=120)
    year: str = Field(max_length=20)
    connector_type: str = Field(max_length=50)
    max_power_kw: float | None = None


class ReviewIn(BaseModel):
    station_id: int
    rating: int = Field(ge=1, le=5)
    comment: str | None = Field(default=None, max_length=1000)


class ReportIn(BaseModel):
    station_id: int
    report_type: str = Field(pattern="^(incorrect_info|broken|unavailable)$")
    description: str = Field(min_length=5, max_length=2000)


@router.get("/vehicles/catalog")
def get_vehicle_catalog(db: Session = Depends(get_db)):
    return db.query(VehicleSpec).all()


@router.get("/vehicles")
def list_my_vehicles(user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    return db.query(Vehicle).filter(Vehicle.user_id == user.id).all()


@router.post("/vehicles", status_code=status.HTTP_201_CREATED)
def add_my_vehicle(body: VehicleIn, user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    v = Vehicle(user_id=user.id, **body.model_dump())
    db.add(v)
    db.commit()
    db.refresh(v)
    return v


@router.delete("/vehicles/{vehicle_id}")
def delete_my_vehicle(vehicle_id: int, user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    v = db.query(Vehicle).filter(Vehicle.id == vehicle_id, Vehicle.user_id == user.id).first()
    if not v:
        raise HTTPException(status_code=404, detail="Vehicle not found")
    db.delete(v)
    db.commit()
    return {"status": "deleted"}


@router.get("/favorites")
def list_favorites(user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    favs = db.query(Favorite).filter(Favorite.user_id == user.id).all()
    return {"station_ids": [f.station_id for f in favs]}


@router.post("/favorites/{station_id}", status_code=status.HTTP_201_CREATED)
def add_favorite(station_id: int, user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    exists = db.query(Favorite).filter(Favorite.user_id == user.id, Favorite.station_id == station_id).first()
    if not exists:
        db.add(Favorite(user_id=user.id, station_id=station_id))
        db.commit()
    return {"status": "saved"}


@router.delete("/favorites/{station_id}")
def remove_favorite(station_id: int, user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    fav = db.query(Favorite).filter(Favorite.user_id == user.id, Favorite.station_id == station_id).first()
    if fav:
        db.delete(fav)
        db.commit()
    return {"status": "removed"}


@router.get("/stations/{station_id}/reviews")
def list_station_reviews(station_id: int, db: Session = Depends(get_db)):
    return (
        db.query(Review)
        .filter(Review.station_id == station_id, Review.moderation_status == "approved")
        .order_by(Review.created_at.desc())
        .all()
    )


@router.post("/reviews", status_code=status.HTTP_201_CREATED)
def create_review(body: ReviewIn, user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    station = db.query(Station).filter(Station.id == body.station_id, Station.deleted_at.is_(None)).first()
    if not station:
        raise HTTPException(status_code=404, detail="Station not found")
    review = Review(user_id=user.id, station_id=body.station_id, rating=body.rating, comment=body.comment)
    db.add(review)
    db.commit()
    db.refresh(review)
    return review


@router.post("/reports", status_code=status.HTTP_201_CREATED)
def create_report(body: ReportIn, user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    station = db.query(Station).filter(Station.id == body.station_id, Station.deleted_at.is_(None)).first()
    if not station:
        raise HTTPException(status_code=404, detail="Station not found")
    report = Report(
        user_id=user.id,
        station_id=body.station_id,
        report_type=body.report_type,
        description=body.description,
    )
    db.add(report)
    db.commit()
    db.refresh(report)
    return report
