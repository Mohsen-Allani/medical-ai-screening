"""Patients of the signed-in doctor: records, visits and trash."""

import re
import uuid
from datetime import datetime, timezone

from flask import Blueprint, abort, g, jsonify

from .auth import doctor_required, json_body, read_date
from .database import doctors, find_patient

bp = Blueprint("patients", __name__)

EDITABLE_FIELDS = ("name", "age", "birthDate", "phoneNumber", "nationalId", "gender")
SEARCHED_FIELDS = ("name", "patientId", "age", "phoneNumber", "nationalId", "gender")


def read_patient_fields(data):
    """Keep only the known fields and check their format."""
    fields = {name: data[name] for name in EDITABLE_FIELDS if data.get(name) not in (None, "")}
    for name, label in (("phoneNumber", "phone number"), ("nationalId", "national ID")):
        if name in fields and not re.fullmatch(r"\d{8}", str(fields[name])):
            abort(400, f"The {label} must have exactly 8 digits")
    if "age" in fields and not (re.fullmatch(r"\d{1,3}", str(fields["age"])) and int(fields["age"]) <= 130):
        abort(400, "The age must be a number between 0 and 130")
    return fields


def own_patient(patient_id, collection="patients"):
    patient = find_patient(g.doctor, patient_id, collection)
    if patient is None:
        abort(404, "Patient not found")
    return patient


def new_visit(data):
    return {
        "id": str(uuid.uuid4()),
        "createdAt": read_date(data.get("createdAt")),
        "notes": data.get("notes"),
        "operations": [],
    }


@bp.post("/add_patient")
@doctor_required(approved=True)
def add_patient():
    fields = read_patient_fields(json_body())
    if "name" not in fields or "age" not in fields:
        abort(400, "Name and age are required")

    # A patient is created during a consultation, so a first visit is opened too.
    visit = new_visit({})
    patient = {"patientId": str(uuid.uuid4()), **fields, "visits": [visit]}
    doctors().update_one({"_id": g.doctor["_id"]}, {"$push": {"patients": patient}})
    return jsonify(message="Patient added", patientId=patient["patientId"], visitId=visit["id"]), 201


@bp.post("/get_patients")
@doctor_required()
def get_patients():
    query = str(json_body().get("query") or "").lower()
    return jsonify(
        [
            patient
            for patient in g.doctor.get("patients", [])
            if any(query in str(patient.get(name, "")).lower() for name in SEARCHED_FIELDS)
        ]
    )


@bp.post("/edit_patient")
@doctor_required(approved=True)
def edit_patient():
    data = json_body()
    patient = own_patient(data.get("patient_id"))
    updates = data.get("updates") or {}
    fields = read_patient_fields(updates)
    if updates.get("nationalId") == "":
        fields["nationalId"] = ""  # optional field, so it can be cleared
    if fields:
        doctors().update_one(
            {"_id": g.doctor["_id"], "patients.patientId": patient["patientId"]},
            {"$set": {f"patients.$.{name}": value for name, value in fields.items()}},
        )
    return jsonify(message="Patient updated")


@bp.post("/get_visits")
@doctor_required()
def get_visits():
    return jsonify(own_patient(json_body().get("patient_id"))["visits"])


@bp.post("/add_visit")
@doctor_required(approved=True)
def add_visit():
    data = json_body()
    patient = own_patient(data.get("patient_id"))
    visit = new_visit(data.get("visit_data") or {})
    doctors().update_one(
        {"_id": g.doctor["_id"], "patients.patientId": patient["patientId"]},
        {"$push": {"patients.$.visits": visit}},
    )
    return jsonify(visitId=visit["id"]), 201


@bp.post("/move_to_trash")
@doctor_required(approved=True)
def move_to_trash():
    patient = own_patient(json_body().get("patient_id"))
    patient["deletedAt"] = datetime.now(timezone.utc).isoformat()
    doctors().update_one(
        {"_id": g.doctor["_id"]},
        {"$pull": {"patients": {"patientId": patient["patientId"]}}, "$push": {"trash": patient}},
    )
    return jsonify(message="Patient moved to trash")


@bp.post("/get_trashed_patients")
@doctor_required()
def get_trashed_patients():
    return jsonify(g.doctor.get("trash", []))


@bp.post("/restore_patient")
@doctor_required(approved=True)
def restore_patient():
    patient = own_patient(json_body().get("patient_id"), "trash")
    patient.pop("deletedAt", None)
    doctors().update_one(
        {"_id": g.doctor["_id"]},
        {"$pull": {"trash": {"patientId": patient["patientId"]}}, "$push": {"patients": patient}},
    )
    return jsonify(message="Patient restored")


@bp.post("/get_doctor_stats")
@doctor_required()
def get_doctor_stats():
    return jsonify(count_activity(g.doctor))


def count_activity(doctor):
    visits = [visit for patient in doctor.get("patients", []) for visit in patient["visits"]]
    return {
        "patients": len(doctor.get("patients", [])),
        "visits": len(visits),
        "predictions": sum(len(visit["operations"]) for visit in visits),
    }
