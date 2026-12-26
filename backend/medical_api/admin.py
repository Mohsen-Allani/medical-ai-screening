"""Admin website: its pages and the data they show."""

import re
from datetime import datetime
from pathlib import Path

from bson import ObjectId
from bson.errors import InvalidId
from flask import Blueprint, abort, current_app, jsonify, redirect, send_from_directory

from .auth import APPROVED, PENDING, REJECTED, admin_required, json_body
from .database import doctors
from .patients import count_activity
from .predictions import list_operations, uploaded_file

bp = Blueprint("admin", __name__, url_prefix="/admin")

PAGES_DIR = Path(__file__).parent / "admin_pages"
PAGES = {"login", "dashboard", "doctors", "training-data"}


@bp.get("/")
def home():
    return redirect("/admin/dashboard")


@bp.get("/<page>")
def page(page):
    if page not in PAGES:
        abort(404)
    return send_from_directory(PAGES_DIR, f"{page}.html")


@bp.get("/static/<path:filename>")
def static_file(filename):
    return send_from_directory(PAGES_DIR / "static", filename)


def summarize(doctor):
    return {
        "id": str(doctor["_id"]),
        "full_name": doctor["full_name"],
        "email": doctor["email"],
        "status": doctor["status"],
        "created_at": doctor["_id"].generation_time.isoformat(),
    }


@bp.get("/api/stats")
@admin_required
def stats():
    totals = {"doctors": 0, "patients": 0, "visits": 0, "predictions": 0}
    by_status = {PENDING: 0, APPROVED: 0, REJECTED: 0}
    for doctor in doctors().find({}, {"password": 0}):
        totals["doctors"] += 1
        by_status[doctor["status"]] += 1
        for name, count in count_activity(doctor).items():
            totals[name] += count
    return jsonify(**totals, status=by_status)


@bp.get("/api/recent-activity")
@admin_required
def recent_activity():
    """Latest sign-ups and predictions. Patient names stay with their doctor."""
    everyone = list(doctors().find({}, {"password": 0}).sort("_id", -1))
    predictions = [
        {
            "doctor": doctor["full_name"],
            "result": operation["result"],
            "created_at": operation["createdAt"],
        }
        for doctor in everyone
        for operation in list_operations(doctor)
    ]
    predictions.sort(key=lambda item: item["created_at"], reverse=True)
    return jsonify(
        doctors=[summarize(doctor) for doctor in everyone[:5]], predictions=predictions[:5]
    )


@bp.post("/api/search-doctors")
@admin_required
def search_doctors():
    data = json_body()
    query = {}
    if data.get("query"):
        pattern = {"$regex": re.escape(str(data["query"])), "$options": "i"}
        query["$or"] = [{"email": pattern}, {"full_name": pattern}]
    if data.get("status") in (PENDING, APPROVED, REJECTED):
        query["status"] = data["status"]
    found = doctors().find(query, {"password": 0, "patients": 0, "trash": 0}).sort("_id", -1)
    return jsonify([summarize(doctor) for doctor in found])


@bp.post("/api/doctor-status")
@admin_required
def update_doctor_status():
    data = json_body()
    if data.get("status") not in (APPROVED, REJECTED):
        abort(400, "The status must be approved or rejected")
    try:
        doctor_id = ObjectId(data.get("doctor_id"))
    except (InvalidId, TypeError):
        abort(400, "Invalid doctor id")
    result = doctors().update_one({"_id": doctor_id}, {"$set": {"status": data["status"]}})
    if result.matched_count == 0:
        abort(404, "Doctor not found")
    return jsonify(message=f"Doctor {data['status']}")


@bp.post("/api/training-data")
@admin_required
def upload_training_data():
    """Store a CSV file that the lab can use to train the next model."""
    file, _ = uploaded_file("file", {".csv"})
    folder = Path(current_app.config["UPLOAD_FOLDER"]) / "training"
    folder.mkdir(parents=True, exist_ok=True)
    filename = f"training_data_{datetime.now():%Y%m%d_%H%M%S}.csv"
    file.save(folder / filename)
    return jsonify(message="File uploaded", filename=filename), 201
