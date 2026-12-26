"""Predictions: run the model, save the result in a visit, list the history."""

import uuid
from datetime import datetime, timezone
from pathlib import Path

from flask import Blueprint, abort, current_app, g, jsonify, request, send_from_directory

from .auth import APPROVED, REJECTED, doctor_required, json_body
from .database import add_operation, doctors, find_patient, find_visit
from .predictors import ModelUnavailable

bp = Blueprint("predictions", __name__)

FREE_TRIALS = 5
IMAGE_EXTENSIONS = {".png", ".jpg", ".jpeg"}
STAGES = range(5)


def uploaded_file(field, extensions):
    file = request.files.get(field)
    if file is None or not file.filename:
        abort(400, "No file provided")
    extension = Path(file.filename).suffix.lower()
    if extensions and extension not in extensions:
        abort(400, f"Accepted formats: {', '.join(sorted(extensions))}")
    return file, extension


def run_model(app_name, content):
    """A pending doctor may try the model a few times before being approved."""
    if current_app.config["APP_NAME"] != app_name:
        abort(404, f"This server does not run the {app_name} model")
    status = g.doctor["status"]
    if status == REJECTED or (status != APPROVED and g.doctor["trial_count"] >= FREE_TRIALS):
        abort(403, "Your account must be approved to make more predictions")
    try:
        result = current_app.extensions["predictor"].predict(content)
    except ModelUnavailable as error:
        abort(503, str(error))
    except ValueError as error:
        abort(400, str(error))
    if status != APPROVED:
        doctors().update_one({"_id": g.doctor["_id"]}, {"$inc": {"trial_count": 1}})
    return result


def own_visit(data):
    patient = find_patient(g.doctor, data.get("patientId"))
    if patient is None:
        abort(404, "Patient not found")
    visit = find_visit(patient, data.get("visitId"))
    if visit is None:
        abort(404, "Visit not found")
    return patient, visit


@bp.post("/predict")
@doctor_required()
def predict():
    file, _ = uploaded_file("file", {".csv"})
    results = run_model("anemia", file.read())
    return jsonify(results[0] if len(results) == 1 else {"results": results})


@bp.post("/predict_image")
@doctor_required()
def predict_image():
    file, _ = uploaded_file("image", IMAGE_EXTENSIONS)
    return jsonify(run_model("retinopathy", file.read()))


def image_folder():
    """Each doctor has a private image folder."""
    return Path(current_app.config["UPLOAD_FOLDER"]) / "images" / str(g.doctor["_id"])


@bp.post("/save_image")
@doctor_required(approved=True)
def save_image():
    file, extension = uploaded_file("image", IMAGE_EXTENSIONS)
    filename = f"{uuid.uuid4()}{extension}"
    image_folder().mkdir(parents=True, exist_ok=True)
    file.save(image_folder() / filename)
    return jsonify(file_url=f"/images/{filename}"), 201


@bp.get("/images/<filename>")
@doctor_required()
def get_image(filename):
    return send_from_directory(image_folder().resolve(), filename)


@bp.post("/save_operation")
@doctor_required(approved=True)
def save_operation():
    """Save a prediction made from blood values."""
    data = json_body()
    patient, visit = own_visit(data)
    operation = data.get("operation")
    if not isinstance(operation, dict) or not operation.get("result"):
        abort(400, "Missing operation")
    operation.setdefault("operationId", str(uuid.uuid4()))
    operation.setdefault("createdAt", datetime.now(timezone.utc).isoformat())
    add_operation(g.doctor["_id"], patient["patientId"], visit["id"], operation)
    return jsonify(message="Prediction saved", patientName=patient["name"]), 201


@bp.post("/save_prediction")
@doctor_required(approved=True)
def save_prediction():
    """Save the stages found on the eye images. One eye is enough."""
    data = json_body()
    patient, visit = own_visit(data)

    eyes = {}
    for eye in ("leftEye", "rightEye"):
        stage = data.get(f"{eye}Stage")
        if stage is None:
            continue
        if stage not in STAGES:
            abort(400, "The stage must be between 0 and 4")
        eyes[eye] = (stage, float(data.get(f"{eye}Confidence") or 0))
    if not eyes:
        abort(400, "Analyze at least one eye before saving")

    sick = any(stage > 0 for stage, _ in eyes.values())
    operation = {
        "operationId": str(uuid.uuid4()),
        "createdAt": data.get("createdAt") or datetime.now(timezone.utc).isoformat(),
        "inputType": "Image",
        "result": "Sick" if sick else "Not sick",
        "probability": max(conf for stage, conf in eyes.values() if (stage > 0) == sick),
    }
    for eye, (stage, confidence) in eyes.items():
        operation[f"{eye}Stage"] = stage
        operation[f"{eye}Confidence"] = confidence
        operation[f"{eye}FileUrl"] = data.get(f"{eye}FileUrl") or ""
    add_operation(g.doctor["_id"], patient["patientId"], visit["id"], operation)
    return jsonify(message="Prediction saved", operationId=operation["operationId"]), 201


@bp.get("/predictions")
@doctor_required()
def get_predictions():
    """All predictions of the signed-in doctor."""
    return jsonify(predictions=list_operations(g.doctor))


def list_operations(doctor):
    return [
        {
            **operation,
            "patientId": patient["patientId"],
            "patientName": patient["name"],
            "visitId": visit["id"],
        }
        for patient in doctor.get("patients", [])
        for visit in patient["visits"]
        for operation in visit["operations"]
    ]
