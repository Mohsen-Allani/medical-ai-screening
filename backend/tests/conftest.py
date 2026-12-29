"""Test fixtures: a throwaway MongoDB database and stub models."""

import uuid

import numpy as np
import pytest
from pymongo import MongoClient

from medical_api import create_app

MONGODB_URI = "mongodb://127.0.0.1:27017/"
ADMIN = {"email": "admin@example.com", "password": "admin-pass-1"}
DOCTOR = {"email": "jane.doe@example.com", "password": "doctor-pass-1"}


class StubForest:
    """Predicts "Megaloblastic" when hemoglobin (Hb) is low."""

    feature_names_in_ = np.array(["Hb", "VGM"])

    def predict(self, rows):
        return (rows["Hb"] < 12).astype(int).to_numpy()

    def predict_proba(self, rows):
        return np.array([[0.1, 0.9] if hb < 12 else [0.8, 0.2] for hb in rows["Hb"]])


class StubNetwork:
    """Always predicts stage 2."""

    def predict(self, images):
        assert images.shape == (1, 299, 299, 3)
        return np.array([[0.05, 0.1, 0.7, 0.1, 0.05]])


@pytest.fixture
def make_client(tmp_path):
    databases = []

    def make(app_name, model=None):
        name = f"medical_apps_test_{uuid.uuid4().hex[:8]}"
        databases.append(name)
        app = create_app(
            app_name,
            {
                "TESTING": True,
                "JWT_SECRET_KEY": "test-secret-that-is-long-enough-for-hs256",
                "MONGODB_URI": MONGODB_URI,
                "MONGODB_DATABASE": name,
                "ADMIN_EMAIL": ADMIN["email"],
                "ADMIN_PASSWORD": ADMIN["password"],
                "UPLOAD_FOLDER": tmp_path / "uploads",
                "MODEL_PATH": tmp_path / "missing-model",
            },
        )
        app.extensions["predictor"]._model = model
        return app.test_client()

    yield make

    client = MongoClient(MONGODB_URI)
    for name in databases:
        client.drop_database(name)


def auth(token):
    return {"Authorization": f"Bearer {token}"}


def sign_in(client, account=DOCTOR, approve=True):
    """Create a doctor, approve the account if asked, and return the auth header."""
    assert client.post("/signup", json=account).status_code == 201
    login = client.post("/login", json=account).get_json()
    if approve:
        admin = auth(client.post("/admin/login", json=ADMIN).get_json()["access_token"])
        body = {"doctor_id": login["doctor_id"], "status": "approved"}
        assert client.post("/admin/api/doctor-status", json=body, headers=admin).status_code == 200
    return auth(login["access_token"])


def add_patient(client, headers, name="Alex Martin"):
    body = {"name": name, "age": 54, "birthDate": "1972-03-01", "gender": "Male"}
    response = client.post("/add_patient", json=body, headers=headers)
    assert response.status_code == 201
    return response.get_json()
