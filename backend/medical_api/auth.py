"""Accounts: doctor sign-up and login, admin login, and the access rules."""

import re
from datetime import datetime, timezone
from functools import wraps

import bcrypt
from bson import ObjectId
from flask import Blueprint, abort, g, jsonify, request
from flask_jwt_extended import (
    create_access_token,
    get_jwt,
    get_jwt_identity,
    verify_jwt_in_request,
)
from pymongo.collation import Collation

from .database import admins, doctors, find_doctor

bp = Blueprint("auth", __name__)

PENDING, APPROVED, REJECTED = "pending", "approved", "rejected"
EMAIL_PATTERN = re.compile(r"[\w.+-]+@([\w-]+\.)+[\w-]{2,}")
MAX_PASSWORD_BYTES = 72  # bcrypt cannot read more


def hash_password(password):
    return bcrypt.hashpw(password.encode(), bcrypt.gensalt())


def password_matches(password, account):
    password = password.encode()
    return len(password) <= MAX_PASSWORD_BYTES and bcrypt.checkpw(password, account["password"])


def account_with_email(accounts, email):
    """Capital letters do not make a different email address."""
    return accounts.find_one({"email": email}, collation=Collation("en", strength=2))


def json_body():
    data = request.get_json(silent=True)
    return data if isinstance(data, dict) else {}


def text_fields(*names):
    """Read required text fields from the JSON body, or answer 400."""
    data = json_body()
    values = [data.get(name) for name in names]
    if not all(isinstance(value, str) and value for value in values):
        abort(400, "Missing fields")
    return values


def check_new_password(password):
    if len(password) < 8 or not re.search(r"[A-Za-z]", password) or not re.search(r"\d", password):
        abort(400, "The password needs at least 8 characters, one letter and one digit")
    if len(password.encode()) > MAX_PASSWORD_BYTES:
        abort(400, "The password is too long")


def read_date(value):
    """Check a date sent by an app. Without one, use the current time."""
    if value is None:
        return datetime.now(timezone.utc).isoformat()
    try:
        datetime.fromisoformat(value.replace("Z", "+00:00"))
    except (AttributeError, ValueError):
        abort(400, "Invalid date")
    return value


def doctor_required(approved=False):
    """Load the signed-in doctor into g.doctor. The id always comes from the token."""

    def decorator(view):
        @wraps(view)
        def wrapper(*args, **kwargs):
            verify_jwt_in_request()
            g.doctor = find_doctor(get_jwt_identity()) if get_jwt().get("role") == "doctor" else None
            if g.doctor is None or g.doctor["status"] == REJECTED:
                abort(401, "Doctor account required")
            if approved and g.doctor["status"] != APPROVED:
                abort(403, "This account is not approved yet")
            return view(*args, **kwargs)

        return wrapper

    return decorator


def admin_required(view):
    @wraps(view)
    def wrapper(*args, **kwargs):
        verify_jwt_in_request()
        if get_jwt().get("role") != "admin" or not admins().find_one({"_id": ObjectId(get_jwt_identity())}):
            abort(401, "Admin account required")
        return view(*args, **kwargs)

    return wrapper


def create_default_admin(app):
    """Create the first admin from ADMIN_EMAIL and ADMIN_PASSWORD."""
    email, password = app.config["ADMIN_EMAIL"], app.config["ADMIN_PASSWORD"]
    with app.app_context():
        if email and password and not account_with_email(admins(), email):
            admins().insert_one(
                {
                    "email": email,
                    "password": hash_password(password),
                    "role": "admin",
                    "created_at": datetime.now(timezone.utc),
                }
            )


@bp.post("/admin/login")
def admin_login():
    email, password = text_fields("email", "password")
    admin = account_with_email(admins(), email)
    if not admin or not password_matches(password, admin):
        abort(401, "Invalid email or password")
    token = create_access_token(str(admin["_id"]), additional_claims={"role": "admin"})
    return jsonify(message="Login successful", access_token=token)


@bp.post("/signup")
def signup():
    email, password = text_fields("email", "password")
    if not EMAIL_PATTERN.fullmatch(email):
        abort(400, "Invalid email address")
    check_new_password(password)
    if account_with_email(doctors(), email):
        abort(400, "This email is already registered")

    names = re.findall(r"[a-zA-Z]+", email.split("@")[0])
    doctors().insert_one(
        {
            "email": email,
            "password": hash_password(password),
            "status": PENDING,
            "full_name": " ".join(["Dr.", *(name.capitalize() for name in names)]),
            "trial_count": 0,
            "patients": [],
            "trash": [],
        }
    )
    return jsonify(message="Account created, waiting for admin approval"), 201


@bp.post("/login")
def login():
    email, password = text_fields("email", "password")
    doctor = account_with_email(doctors(), email)
    if not doctor or not password_matches(password, doctor):
        abort(401, "Invalid email or password")
    if doctor["status"] == REJECTED:
        abort(403, "This account was not approved")
    token = create_access_token(str(doctor["_id"]), additional_claims={"role": "doctor"})
    return jsonify(
        message="Login successful",
        doctor_id=str(doctor["_id"]),
        access_token=token,
        status=doctor["status"],
        trial_count=doctor["trial_count"],
    )


@bp.post("/get_doctor_info")
@doctor_required()
def get_doctor_info():
    return jsonify(
        doctor_id=str(g.doctor["_id"]),
        email=g.doctor["email"],
        full_name=g.doctor["full_name"],
        status=g.doctor["status"],
        trial_count=g.doctor["trial_count"],
    )


@bp.post("/change_password")
@doctor_required()
def change_password():
    current, new = text_fields("current_password", "new_password")
    if not password_matches(current, g.doctor):
        abort(403, "Current password is incorrect")
    check_new_password(new)
    doctors().update_one({"_id": g.doctor["_id"]}, {"$set": {"password": hash_password(new)}})
    return jsonify(message="Password updated successfully")


@bp.post("/change_email")
@doctor_required()
def change_email():
    new_email, password = text_fields("new_email", "password")
    if not password_matches(password, g.doctor):
        abort(403, "Password is incorrect")
    if not EMAIL_PATTERN.fullmatch(new_email):
        abort(400, "Invalid email address")
    owner = account_with_email(doctors(), new_email)
    if owner and owner["_id"] != g.doctor["_id"]:
        abort(400, "This email is already registered")
    doctors().update_one({"_id": g.doctor["_id"]}, {"$set": {"email": new_email}})
    return jsonify(message="Email updated successfully")
