import os
import random
import string
import pytest
import requests
from dotenv import load_dotenv

load_dotenv(dotenv_path=os.path.join(os.path.dirname(__file__), "..", ".env"))


def _rand_suffix(n: int = 6) -> str:
    return "".join(random.choices(string.ascii_lowercase + string.digits, k=n))


@pytest.fixture(scope="session")
def base_url() -> str:
    return os.getenv("BASE_URL", "http://localhost")


@pytest.fixture(scope="session")
def http():
    session = requests.Session()
    session.headers.update({"Content-Type": "application/json"})
    yield session
    session.close()


@pytest.fixture(scope="session")
def user_credentials() -> dict:
    # Use env overrides if provided
    name = os.getenv("TEST_USER_NAME", f"tester-{_rand_suffix()}")
    email = os.getenv("TEST_USER_EMAIL", f"tester-{_rand_suffix()}@example.com")
    password = os.getenv("TEST_USER_PASSWORD", "testpass123")
    return {"name": name, "email": email, "password": password}


@pytest.fixture(scope="session")
def auth_token(base_url, http, user_credentials) -> str:
    # Try to create user, if exists then sign in
    add_user_url = f"{base_url}/user/add-user"
    signin_url = f"{base_url}/user/signin"

    # Attempt signup
    r = http.post(add_user_url, json=user_credentials, timeout=20)
    if r.status_code == 201:
        token = r.json().get("token")
        assert token, "Signup succeeded but no token returned"
        return token

    # If already exists, login
    r = http.post(signin_url, json={
        "email": user_credentials["email"],
        "password": user_credentials["password"],
    }, timeout=20)
    assert r.status_code == 200, f"Login failed: {r.status_code} {r.text}"
    token = r.json().get("token")
    assert token, "Login succeeded but no token returned"
    return token


@pytest.fixture()
def auth_headers(auth_token):
    # Backend expects the raw JWT in Authorization header (no Bearer prefix)
    return {"Authorization": auth_token}
