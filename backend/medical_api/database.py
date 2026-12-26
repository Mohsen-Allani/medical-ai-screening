"""MongoDB access.

Each doctor document embeds its patients, their visits and the predictions
("operations") made during each visit. Deleted patients move to "trash".
"""

from bson import ObjectId
from flask import current_app
from pymongo import MongoClient


def connect(app):
    if not app.config["JWT_SECRET_KEY"]:
        raise RuntimeError("JWT_SECRET_KEY is not set. Copy .env.example to .env and fill it in.")
    client = MongoClient(app.config["MONGODB_URI"], serverSelectionTimeoutMS=5000)
    app.extensions["db"] = client[app.config["MONGODB_DATABASE"]]
    app.extensions["db"]["doctors"].create_index("email", unique=True)


def doctors():
    return current_app.extensions["db"]["doctors"]


def admins():
    return current_app.extensions["db"]["admin"]


def find_doctor(doctor_id):
    return doctors().find_one({"_id": ObjectId(doctor_id)})


def find_patient(doctor, patient_id, collection="patients"):
    return next(
        (p for p in doctor.get(collection, []) if p["patientId"] == patient_id), None
    )


def find_visit(patient, visit_id):
    return next((v for v in patient.get("visits", []) if v["id"] == visit_id), None)


def add_operation(doctor_id, patient_id, visit_id, operation):
    """Append one prediction to a visit."""
    doctors().update_one(
        {"_id": ObjectId(doctor_id)},
        {"$push": {"patients.$[p].visits.$[v].operations": operation}},
        array_filters=[{"p.patientId": patient_id}, {"v.id": visit_id}],
    )
