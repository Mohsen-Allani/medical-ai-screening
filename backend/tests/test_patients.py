import pytest
from conftest import DOCTOR, add_patient, sign_in


@pytest.fixture
def client(make_client):
    return make_client("anemia")


def patients(client, headers, query=""):
    return client.post("/get_patients", json={"query": query}, headers=headers).get_json()


def test_add_search_and_edit(client):
    headers = sign_in(client)
    created = add_patient(client, headers)
    assert patients(client, headers, "alex")[0]["birthDate"] == "1972-03-01"
    assert patients(client, headers, "nobody") == []

    body = {
        "patient_id": created["patientId"],
        "updates": {"phoneNumber": "20123456", "visits": [], "patientId": "changed"},
    }
    assert client.post("/edit_patient", json=body, headers=headers).status_code == 200
    patient = patients(client, headers)[0]
    assert patient["phoneNumber"] == "20123456"
    assert patient["patientId"] == created["patientId"]
    assert len(patient["visits"]) == 1

    for national_id in ("01234567", ""):
        body["updates"] = {"nationalId": national_id}
        assert client.post("/edit_patient", json=body, headers=headers).status_code == 200
        assert patients(client, headers)[0]["nationalId"] == national_id

    for wrong in ({"phoneNumber": "123"}, {"age": "abc"}, {"age": 200}):
        body["updates"] = wrong
        assert client.post("/edit_patient", json=body, headers=headers).status_code == 400


def test_trash_keeps_the_visits(client):
    headers = sign_in(client)
    body = {"patient_id": add_patient(client, headers)["patientId"]}

    assert client.post("/move_to_trash", json=body, headers=headers).status_code == 200
    assert patients(client, headers) == []
    assert "deletedAt" in client.post("/get_trashed_patients", headers=headers).get_json()[0]

    assert client.post("/restore_patient", json=body, headers=headers).status_code == 200
    restored = patients(client, headers)[0]
    assert "deletedAt" not in restored
    assert len(restored["visits"]) == 1


def test_a_doctor_cannot_reach_the_patients_of_another(client):
    owner = sign_in(client)
    created = add_patient(client, owner)
    intruder = sign_in(client, {**DOCTOR, "email": "other@example.com"})
    body = {"patient_id": created["patientId"]}

    assert patients(client, intruder) == []
    for route in ("get_visits", "add_visit", "edit_patient", "move_to_trash"):
        assert client.post(f"/{route}", json=body, headers=intruder).status_code == 404
