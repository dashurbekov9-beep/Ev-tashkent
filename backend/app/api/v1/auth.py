from datetime import datetime, timezone
from fastapi import APIRouter, Depends, HTTPException, status
from pydantic import BaseModel, Field
from sqlalchemy.orm import Session
from app.core.database import get_db
from app.core.security import create_access_token, get_current_user, hash_password, record_user_activity, verify_password
from app.models import OAuthAccount, User

router = APIRouter(prefix="/api/v1", tags=["Auth & Users"])


class EmailRegisterIn(BaseModel):
    email: str = Field(min_length=5, max_length=255)
    password: str = Field(min_length=8, max_length=128)
    full_name: str | None = Field(default=None, max_length=120)
    preferred_language: str = Field(default="uz", pattern="^(uz|ru|en)$")


class EmailLoginIn(BaseModel):
    email: str
    password: str


class OAuthLoginIn(BaseModel):
    provider_user_id: str
    email: str
    full_name: str | None = None


class TokenOut(BaseModel):
    access_token: str
    token_type: str = "bearer"


@router.post("/auth/email/register", response_model=TokenOut, status_code=status.HTTP_201_CREATED)
def register_email(body: EmailRegisterIn, db: Session = Depends(get_db)):
    email = body.email.strip().lower()
    existing = db.query(User).filter(User.email == email, User.deleted_at.is_(None)).first()
    if existing:
        raise HTTPException(status_code=409, detail="An account with this email already exists")

    user = User(
        email=email,
        password_hash=hash_password(body.password),
        full_name=body.full_name,
        preferred_language=body.preferred_language,
    )
    db.add(user)
    db.commit()
    db.refresh(user)
    record_user_activity(db, user.id)
    return TokenOut(access_token=create_access_token(user.id))


@router.post("/auth/email/login", response_model=TokenOut)
def login_email(body: EmailLoginIn, db: Session = Depends(get_db)):
    email = body.email.strip().lower()
    user = db.query(User).filter(User.email == email, User.deleted_at.is_(None)).first()
    if not user or not user.password_hash or not verify_password(body.password, user.password_hash):
        raise HTTPException(status_code=401, detail="Invalid email or password")
    if user.is_restricted or not user.is_active:
        raise HTTPException(status_code=403, detail="Account is restricted")

    record_user_activity(db, user.id)
    return TokenOut(access_token=create_access_token(user.id))


def _handle_oauth(provider: str, body: OAuthLoginIn, db: Session) -> TokenOut:
    email = body.email.strip().lower()
    oauth = (
        db.query(OAuthAccount)
        .filter(OAuthAccount.provider == provider, OAuthAccount.provider_user_id == body.provider_user_id)
        .first()
    )
    if oauth:
        user = db.query(User).filter(User.id == oauth.user_id, User.deleted_at.is_(None)).first()
        if not user:
            raise HTTPException(status_code=404, detail="Linked user not found")
    else:
        user = db.query(User).filter(User.email == email, User.deleted_at.is_(None)).first()
        if not user:
            user = User(email=email, full_name=body.full_name)
            db.add(user)
            db.commit()
            db.refresh(user)
        db.add(OAuthAccount(user_id=user.id, provider=provider, provider_user_id=body.provider_user_id))
        db.commit()

    record_user_activity(db, user.id)
    return TokenOut(access_token=create_access_token(user.id))


@router.post("/auth/google", response_model=TokenOut)
def login_google(body: OAuthLoginIn, db: Session = Depends(get_db)):
    return _handle_oauth("google", body, db)


@router.post("/auth/apple", response_model=TokenOut)
def login_apple(body: OAuthLoginIn, db: Session = Depends(get_db)):
    return _handle_oauth("apple", body, db)


@router.get("/users/me")
def get_me(user: User = Depends(get_current_user)):
    return {
        "id": user.id,
        "email": user.email,
        "full_name": user.full_name,
        "preferred_language": user.preferred_language,
        "created_at": user.created_at,
    }


@router.delete("/auth/delete-account")
def delete_account(user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    user.deleted_at = datetime.now(timezone.utc)
    user.is_active = False
    db.commit()
    return {"status": "deleted"}
