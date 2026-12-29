import io

import pytest
from conftest import ADMIN, DOCTOR, StubForest, StubNetwork, add_patient, auth, sign_in
from PIL import Image


def csv_file(text="VGM,Hb\n110,8.5\n"):
    return {"file": (io.BytesIO(text.encode()), "values.csv")}


def eye_image():
    buffer = io.BytesIO()
    Image.new("RGB", (640, 480), "darkred").save(buffer, "JPEG")
    return {"image": (io.BytesIO(buffer.getvalue()), "eye.jpg")}


def ids(created):
    return {"patientId": created["patientId"], "visitId": created["visitId"]}


def test_blood_values_from_prediction_to_history(make_client):
    client = make_client("anemia", StubForest())
    headers = sign_in(client)
    created = add_patient(client, headers)

    result = client.post("/predict", data=csv_file(), headers=headers).get_json()
    assert result == {"prediction": "Megaloblastic", "probability": 0.9}

    operation = {"result": "Megaloblastic", "probability": 0.9, "inputs": {"Hb": "8.5"}}
    saved = client.post("/save_operation", json={**ids(created), "operation": operation}, headers=headers)
    assert saved.get_json()["patientName"] == "Alex Martin"

    history = client.get("/predictions", headers=headers).get_json()["predictions"]
    assert history[0]["patientName"] == "Alex Martin"
    assert history[0]["inputs"] == {"Hb": "8.5"}
    assert client.post("/get_doctor_stats", headers=headers).get_json() == {
        "patients": 1,
        "visits": 1,
        "predictions": 1,
    }

    admin = auth(client.post("/admin/login", json=ADMIN).get_json()["access_token"])
    activity = client.get("/admin/api/recent-activity", headers=admin).get_json()
    assert activity["predictions"][0]["result"] == "Megaloblastic"
    assert "Alex Martin" not in str(activity)


def test_csv_with_several_rows_and_missing_column(make_client):
    client = make_client("anemia", StubForest())
    headers = sign_in(client)
    several = client.post("/predict", data=csv_file("Hb,VGM\n8,110\n14,90\n"), headers=headers)
    assert [row["prediction"] for row in several.get_json()["results"]] == ["Megaloblastic", "Not megaloblastic"]
    missing = client.post("/predict", data=csv_file("Hb\n8\n"), headers=headers)
    assert missing.status_code == 400
    assert "VGM" in missing.get_json()["error"]
    empty = client.post("/predict", data=csv_file("Hb,VGM\n,110\n"), headers=headers)
    assert empty.status_code == 400
    assert "Hb" in empty.get_json()["error"]


@pytest.mark.parametrize(
    "change",
    [{"result": "Cured"}, {"probability": 7}, {"probability": None}, {"createdAt": 5}, {"createdAt": "soon"}],
)
def test_a_wrong_result_is_not_saved(make_client, change):
    client = make_client("anemia", StubForest())
    headers = sign_in(client)
    created = add_patient(client, headers)
    good = {"result": "Megaloblastic", "probability": 0.9, "createdAt": "2026-01-05T10:00:00.000Z"}

    def save(operation):
        body = {**ids(created), "operation": operation}
        return client.post("/save_operation", json=body, headers=headers).status_code

    assert save({**good, **change}) == 400
    assert save(good) == 201
    assert len(client.get("/predictions", headers=headers).get_json()["predictions"]) == 1


def test_missing_model_is_reported_not_invented(make_client):
    client = make_client("anemia")
    headers = sign_in(client)
    assert client.get("/health").get_json()["model_available"] is False
    assert client.post("/predict", data=csv_file(), headers=headers).status_code == 503


def test_pending_doctor_has_five_free_predictions(make_client):
    client = make_client("anemia", StubForest())
    headers = sign_in(client, approve=False)
    codes = [client.post("/predict", data=csv_file(), headers=headers).status_code for _ in range(6)]
    assert codes == [200] * 5 + [403]


def test_eye_image_from_prediction_to_history(make_client):
    client = make_client("retinopathy", StubNetwork())
    headers = sign_in(client)
    created = add_patient(client, headers)

    result = client.post("/predict_image", data=eye_image(), headers=headers).get_json()
    assert result["stage"] == 2
    url = client.post("/save_image", data=eye_image(), headers=headers).get_json()["file_url"]

    body = {**ids(created), "leftEyeStage": 2, "leftEyeConfidence": 0.7, "leftEyeFileUrl": url}
    assert client.post("/save_prediction", json=body, headers=headers).status_code == 201
    saved = client.get("/predictions", headers=headers).get_json()["predictions"][0]
    assert (saved["result"], saved["probability"]) == ("Sick", 0.7)
    assert "rightEyeStage" not in saved

    intruder = sign_in(client, {**DOCTOR, "email": "other@example.com"})
    assert client.get(url, headers=headers).status_code == 200
    assert client.get(url, headers=intruder).status_code == 404
    assert client.get(url).status_code == 401
    assert client.post("/save_prediction", json=body, headers=intruder).status_code == 404


def test_one_healthy_eye_is_not_sick(make_client):
    client = make_client("retinopathy", StubNetwork())
    headers = sign_in(client)
    created = add_patient(client, headers)
    body = {**ids(created), "rightEyeStage": 0, "rightEyeConfidence": 0.8}
    client.post("/save_prediction", json=body, headers=headers)
    assert client.get("/predictions", headers=headers).get_json()["predictions"][0]["result"] == "Not sick"

    for bad in ({}, {"leftEyeStage": 7}, {"leftEyeStage": "unknown"}):
        response = client.post("/save_prediction", json={**ids(created), **bad}, headers=headers)
        assert response.status_code == 400


def test_a_text_file_is_not_an_image(make_client):
    client = make_client("retinopathy", StubNetwork())
    headers = sign_in(client)
    fake = {"image": (io.BytesIO(b"hello"), "eye.png")}
    assert client.post("/predict_image", data=fake, headers=headers).status_code == 400
