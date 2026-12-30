
import uuid
from datetime import datetime, timezone

from fastapi import FastAPI, Depends, HTTPException
from fastapi.security import HTTPBearer, HTTPAuthorizationCredentials
from sqlalchemy.orm import Session
from sqlalchemy.exc import IntegrityError

from auth.schemas import (
    RegisterRequest,
    LoginRequest,
    RefreshTokenRequest,
    PlayerMeResponse
)
from auth.database import get_db
from auth.models import Player, PlayerIdentity, AuthSession
from auth.security import hash_password, verify_password
from auth.tokens import (
    create_access_token,
    create_refresh_token,
    hash_refresh_token,
    get_refresh_token_expiry,
    verify_access_token
)


app = FastAPI(
    title="Lumora Authentication API",
    description="Authentication service for Lumora game",
    version="1.0.0"
)
security = HTTPBearer()

def get_current_session(
    credentials: HTTPAuthorizationCredentials = Depends(security),
    db: Session = Depends(get_db)
):
    token = credentials.credentials

    try:
        payload = verify_access_token(token)
        player_id = uuid.UUID(payload["sub"])
        session_id = uuid.UUID(payload["sid"])

    except (ValueError, KeyError, TypeError):
        raise HTTPException(
            status_code=401,
            detail="Invalid or expired access token."
        )

    session = db.query(AuthSession).filter(
        AuthSession.session_id == session_id,
        AuthSession.player_id == player_id
    ).first()

    if not session:
        raise HTTPException(
            status_code=401,
            detail="Authentication session not found."
        )

    now = datetime.now(timezone.utc)

    if session.revoked_at is not None or session.expires_at <= now:
        raise HTTPException(
            status_code=401,
            detail="Authentication session expired or revoked."
        )

    player = db.query(Player).filter(
        Player.player_id == player_id
    ).first()

    if not player or player.account_status != "active":
        raise HTTPException(
            status_code=403,
            detail="Account is not active."
        )

    return session


@app.get("/")
def home():
    return {
        "message": "Welcome to Lumora Authentication API",
        "status": "running"
    }


@app.get("/health")
def health_check():
    return {
        "status": "healthy"
    }


@app.post("/api/v1/auth/register", status_code=201)
def register_player(
    player: RegisterRequest,
    db: Session = Depends(get_db)
):

    username = player.username.strip().lower()
    email = str(player.email).strip().lower()

    if len(username) < 3:
        raise HTTPException(
            status_code=422,
            detail="Username must contain at least 3 characters."
        )

    # Check whether username already exists
    existing_username = db.query(Player).filter(
        Player.username == username
    ).first()

    if existing_username:
        raise HTTPException(
            status_code=409,
            detail={
                "code": "USERNAME_TAKEN",
                "message": "Username is already taken."
            }
        )


    existing_email = db.query(PlayerIdentity).filter(
        PlayerIdentity.email == email
    ).first()

    if existing_email:
        raise HTTPException(
            status_code=409,
            detail={
                "code": "EMAIL_TAKEN",
                "message": "Email is already registered."
            }
        )

    # Hash password using Argon2
    hashed_password = hash_password(player.password)

    try:
        # Create player
        new_player = Player(
            username=username
        )

        db.add(new_player)

        # Generate player_id before creating identity
        db.flush()

        # Create player identity
        new_identity = PlayerIdentity(
            player_id=new_player.player_id,
            provider="email",
            provider_subject=email,
            email=email,
            email_verified=False,
            password_hash=hashed_password
        )

        db.add(new_identity)

        # Save both records atomically
        db.commit()

        return {
            "success": True,
            "message": "Registration successful. Please log in.",
            "player_id": str(new_player.player_id)
        }

    except IntegrityError:
        db.rollback()

        raise HTTPException(
            status_code=409,
            detail={
                "code": "REGISTRATION_CONFLICT",
                "message": "Username or email is already registered."
            }
        )
@app.post("/api/v1/auth/login")
def login_player(
    credentials: LoginRequest,
    db: Session = Depends(get_db)
):
    email = str(credentials.email).strip().lower()

    # Find identity using email
    identity = db.query(PlayerIdentity).filter(
        PlayerIdentity.email == email
    ).first()

    # Reject invalid email or password
    if not identity or not verify_password(
        credentials.password,
        identity.password_hash
    ):
        raise HTTPException(
            status_code=401,
            detail={
                "code": "INVALID_CREDENTIALS",
                "message": "Invalid email or password."
            }
        )

    # Find associated player
    player = db.query(Player).filter(
        Player.player_id == identity.player_id
    ).first()

    if not player or player.account_status != "active":
        raise HTTPException(
            status_code=403,
            detail={
                "code": "ACCOUNT_INACTIVE",
                "message": "This account is not active."
            }
        )

    # Generate session ID
    session_id = uuid.uuid4()

    # Generate tokens
    access_token = create_access_token(
        str(player.player_id),
        str(session_id)
    )

    refresh_token = create_refresh_token()

    # Store only refresh token hash
    new_session = AuthSession(
        session_id=session_id,
        player_id=player.player_id,
        refresh_token_hash=hash_refresh_token(refresh_token),
        expires_at=get_refresh_token_expiry()
    )

    try:
        db.add(new_session)

        player.last_login_at = datetime.now(timezone.utc)

        db.commit()

    except IntegrityError:
        db.rollback()
        raise HTTPException(
            status_code=500,
            detail="Unable to create authentication session."
        )

    return {
        "success": True,
        "message": "Login successful.",
        "token_type": "Bearer",
        "access_token": access_token,
        "refresh_token": refresh_token,
        "expires_in": 1800,
        "player": {
            "player_id": str(player.player_id),
            "username": player.username
        }
    }

@app.post("/api/v1/auth/refresh")
def refresh_access_token(
    credentials: RefreshTokenRequest,
    db: Session = Depends(get_db)
):
    # Hash the incoming refresh token
    token_hash = hash_refresh_token(credentials.refresh_token)

    now = datetime.now(timezone.utc)

    # Find and lock the active session
    session = db.query(AuthSession).filter(
        AuthSession.refresh_token_hash == token_hash
    ).with_for_update().first()

    if not session:
        raise HTTPException(
            status_code=401,
            detail="Invalid refresh token."
        )

    # Reject revoked or expired sessions
    if session.revoked_at is not None or session.expires_at <= now:
        raise HTTPException(
            status_code=401,
            detail="Refresh token expired or revoked."
        )

    # Find associated player
    player = db.query(Player).filter(
        Player.player_id == session.player_id
    ).first()

    if not player or player.account_status != "active":
        raise HTTPException(
            status_code=403,
            detail="Account is not active."
        )

    # Generate new tokens
    new_access_token = create_access_token(
        str(player.player_id),
        str(session.session_id)
    )

    new_refresh_token = create_refresh_token()

    # Rotate refresh token in the existing session
    session.refresh_token_hash = hash_refresh_token(new_refresh_token)
    session.expires_at = get_refresh_token_expiry()
    session.last_active_at = now

    try:
        db.commit()
    except Exception:
        db.rollback()
        raise HTTPException(
            status_code=500,
            detail="Unable to refresh authentication session."
        )

    return {
        "success": True,
        "message": "Token refreshed successfully.",
        "token_type": "Bearer",
        "access_token": new_access_token,
        "refresh_token": new_refresh_token,
        "expires_in": 1800
    }
@app.post("/api/v1/auth/logout")
def logout_player(
    session: AuthSession = Depends(get_current_session),
    db: Session = Depends(get_db)
):
    session.revoked_at = datetime.now(timezone.utc)

    try:
        db.commit()
    except Exception:
        db.rollback()
        raise HTTPException(
            status_code=500,
            detail="Unable to logout."
        )

    return {
        "success": True,
        "message": "Logout successful."
    }

@app.get("/api/v1/auth/me", response_model=PlayerMeResponse)
def get_my_profile(
    session: AuthSession = Depends(get_current_session),
    db: Session = Depends(get_db)
):
    player = db.query(Player).filter(
        Player.player_id == session.player_id
    ).first()

    if not player:
        raise HTTPException(
            status_code=404,
            detail="Player not found."
        )

    identity = db.query(PlayerIdentity).filter(
        PlayerIdentity.player_id == player.player_id,
        PlayerIdentity.provider == "email"
    ).first()

    if not identity:
        raise HTTPException(
            status_code=404,
            detail="Player email identity not found."
        )

    return {
        "success": True,
        "player": {
            "player_id": str(player.player_id),
            "username": player.username,
            "email": identity.email,
            "email_verified": identity.email_verified,
            "account_status": player.account_status,
            "created_at": player.created_at
        }
    }
