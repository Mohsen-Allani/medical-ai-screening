import pytest
from conftest import ADMIN, DOCTOR, add_patient, auth, sign_in


@pytest.fixture
def client(make_client):
    return make_client("anemia")


def test_approval_is_visible_to_the_doctor(client):
    pending = sign_in(client, approve=False)
    assert client.post("/get_doctor_info", headers=pending).get_json()["status"] == "pending"

    other = {**DOCTOR, "email": "approved@example.com"}
    approved = sign_in(client, other)
    info = client.post("/get_doctor_info", headers=approved).get_json()
    assert info["status"] == "approved"
    assert info["full_name"] == "Dr. Approved"


def test_pending_doctor_cannot_manage_patients(client):
    headers = sign_in(client, approve=False)
    response = client.post("/add_patient", json={"name": "A", "age": 3}, headers=headers)
    assert response.status_code == 403


@pytest.mark.parametrize(
    "account",
    [
        {"email": "not-an-email", "password": "doctor-pass-1"},
        {"email": "a@example.com", "password": "short1"},
        {"email": "a@example.com", "password": "only-letters"},
        {"email": "a@example.com", "password": "a1" * 40},
        {"email": {"$ne": None}, "password": "doctor-pass-1"},
        {},
    ],
)
def test_signup_refuses_bad_values(client, account):
    assert client.post("/signup", json=account).status_code == 400


def test_login_errors_do_not_reveal_which_field_is_wrong(client):
    sign_in(client)
    wrong_password = client.post("/login", json={**DOCTOR, "password": "wrong-pass-1"})
    unknown_email = client.post("/login", json={**DOCTOR, "email": "nobody@example.com"})
    assert wrong_password.status_code == unknown_email.status_code == 401
    assert wrong_password.get_json() == unknown_email.get_json()


def test_change_password_and_email(client):
    headers = sign_in(client)
    body = {"current_password": "wrong", "new_password": "new-pass-22"}
    assert client.post("/change_password", json=body, headers=headers).status_code == 403
    body["current_password"] = DOCTOR["password"]
    assert client.post("/change_password", json=body, headers=headers).status_code == 200

    body = {"new_email": "new@example.com", "password": "new-pass-22"}
    assert client.post("/change_email", json=body, headers=headers).status_code == 200
    account = {"email": "new@example.com", "password": "new-pass-22"}
    assert client.post("/login", json=account).status_code == 200


def test_doctor_token_does_not_open_the_admin_api(client):
    headers = sign_in(client)
    assert client.get("/admin/api/stats", headers=headers).status_code == 401
    assert client.get("/admin/api/stats").status_code == 401


def test_admin_pages_and_search(client):
    sign_in(client)
    for page in ("login", "dashboard", "doctors", "training-data", "static/admin.js"):
        assert client.get(f"/admin/{page}").status_code == 200
    assert client.get("/admin/unknown").status_code == 404

    admin = auth(client.post("/admin/login", json=ADMIN).get_json()["access_token"])
    found = client.post("/admin/api/search-doctors", json={"query": "JANE"}, headers=admin).get_json()
    assert [doctor["email"] for doctor in found] == [DOCTOR["email"]]
    assert "password" not in found[0]
    none = client.post("/admin/api/search-doctors", json={"query": ".*"}, headers=admin).get_json()
    assert none == []


def test_a_very_long_password_is_refused_at_login(client):
    sign_in(client)
    assert client.post("/login", json={**DOCTOR, "password": "a1" * 40}).status_code == 401


def test_capital_letters_do_not_make_a_new_email(client):
    sign_in(client)
    same = {**DOCTOR, "email": DOCTOR["email"].title()}
    assert client.post("/signup", json=same).status_code == 400
    assert client.post("/login", json=same).status_code == 200


def test_a_rejected_doctor_loses_access(client):
    headers = sign_in(client)
    created = add_patient(client, headers)
    doctor_id = client.post("/login", json=DOCTOR).get_json()["doctor_id"]
    admin = auth(client.post("/admin/login", json=ADMIN).get_json()["access_token"])
    body = {"doctor_id": doctor_id, "status": "rejected"}
    assert client.post("/admin/api/doctor-status", json=body, headers=admin).status_code == 200

    assert client.post("/get_patients", headers=headers).status_code == 401
    visits = client.post("/get_visits", json={"patient_id": created["patientId"]}, headers=headers)
    assert visits.status_code == 401
    assert client.post("/login", json=DOCTOR).status_code == 403
