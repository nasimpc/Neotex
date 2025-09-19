import os
import re
import time
import base64
import quopri
import pytest
import requests


@pytest.mark.timeout(30)
def test_homepage(base_url, http):
    r = http.get(f"{base_url}/", timeout=10)
    assert r.status_code in (200, 304)


@pytest.mark.timeout(30)
def test_signup_then_login_flow(base_url, http):
    # Use unique email to avoid collision
    from uuid import uuid4

    email = f"pytest-{uuid4().hex[:10]}@example.com"
    name = "pytest-user"
    password = "testpass123"

    # Signup
    r = http.post(f"{base_url}/user/add-user", json={
        "name": name,
        "email": email,
        "password": password,
    }, timeout=20)
    assert r.status_code in (201, 409), r.text  # 409 if already exists (unlikely for uuid email)

    # Login
    r = http.post(f"{base_url}/user/signin", json={
        "email": email,
        "password": password,
    }, timeout=20)
    assert r.status_code == 200, r.text
    body = r.json()
    assert body.get("token"), "Token not returned on login"


@pytest.mark.timeout(30)
def test_emojify_create_and_list_and_delete(base_url, http, auth_headers):
    # Create
    payload = {"text": "I am happy"}
    r = http.post(f"{base_url}/text/emojify", headers=auth_headers, json=payload, timeout=20)
    assert r.status_code == 201, r.text
    body = r.json()
    created = body.get("prediction")
    assert created and created.get("id") and created.get("text")
    created_id = created["id"]

    # List
    r = http.get(f"{base_url}/text/get-texts", headers=auth_headers, timeout=20)
    assert r.status_code == 200, r.text
    items = r.json().get("allTexts", [])
    assert any(item.get("id") == created_id for item in items)

    # Delete
    r = http.delete(f"{base_url}/text/delete-text/{created_id}", headers=auth_headers, timeout=20)
    assert r.status_code == 200, r.text

    # Verify deletion
    r = http.get(f"{base_url}/text/get-texts", headers=auth_headers, timeout=20)
    assert r.status_code == 200, r.text
    items = r.json().get("allTexts", [])
    assert all(item.get("id") != created_id for item in items)


@pytest.mark.timeout(30)
def test_forgot_password_known_and_unknown_email(base_url, http, user_credentials):
    # Known email (created by auth fixtures or existing in DB) should return 200/202
    r = http.post(
        f"{base_url}/password/forgotpassword",
        json={"email": user_credentials["email"]},
        timeout=20,
    )
    assert r.status_code in (200, 202), r.text

    # Unknown email should return 404
    r = http.post(
        f"{base_url}/password/forgotpassword",
        json={"email": "no-such-user-xyz@example.com"},
        timeout=20,
    )
    assert r.status_code == 404, r.text


@pytest.mark.timeout(30)
def test_reset_password_with_invalid_token_rejected(base_url, http):
    payload = {"token": "invalid.or.expired.token", "password": "newStrongP@ss1"}
    r = http.post(f"{base_url}/password/reset", json=payload, timeout=20)
    assert r.status_code in (400, 401), r.text


@pytest.mark.timeout(60)
def test_reset_password_with_valid_token(base_url, http, user_credentials, auth_headers):
    # Request reset email via Haskell service routed at /password/forgotpassword
    r = http.post(
        f"{base_url}/password/forgotpassword",
        json={"email": user_credentials["email"]},
        timeout=20,
    )
    assert r.status_code in (200, 202), r.text

    # Poll MailHog API for the latest email to the user
    mailhog_base = os.getenv("MAILHOG_BASE", "http://localhost:8025")
    token = None
    deadline = time.time() + 30
    while time.time() < deadline and not token:
        # Search by recipient
        resp = requests.get(
            f"{mailhog_base}/api/v2/search",
            params={"kind": "to", "query": user_credentials["email"], "limit": 5},
            timeout=10,
        )
        assert resp.status_code == 200, resp.text
        data = resp.json()
        items = data.get("items", [])
        for it in items:
            # Collect possible bodies: top-level and MIME parts
            sources = []
            content_body = (it.get("Content", {}) or {}).get("Body", "") or ""
            sources.append(content_body)
            for part in (it.get("MIME", {}) or {}).get("Parts", []) or []:
                body = part.get("Body", "") or ""
                enc = (part.get("Headers", {}) or {}).get("Content-Transfer-Encoding", [""])[0].lower()
                if enc == "base64":
                    try:
                        body = base64.b64decode(body).decode("utf-8", errors="ignore")
                    except Exception:
                        pass
                elif enc in ("quoted-printable", "quotedprintable"):
                    try:
                        body = quopri.decodestring(body).decode("utf-8", errors="ignore")
                    except Exception:
                        pass
                sources.append(body)

            # Try to extract token from any body. Prefer decoded quoted-printable content first.
            for body in sources:
                # Unconditionally try to decode quoted-printable to normalize '=3D' etc.
                try:
                    qp_body = quopri.decodestring(body).decode("utf-8", errors="ignore")
                except Exception:
                    qp_body = body

                # First try to capture from a reset URL param in decoded body
                m = re.search(r"reset-password\?token=([A-Za-z0-9._-]+)", qp_body)
                if not m:
                    # Fallback to generic token= capture
                    m = re.search(r"token=([A-Za-z0-9._-]+)", qp_body)
                if not m:
                    # As a last resort, try the raw (non-decoded) body
                    m = re.search(r"token=([A-Za-z0-9._-]+)", body)

                if m:
                    token = m.group(1)
                    # Clean up possible leading '3D' artifact from quoted-printable
                    if token.startswith("3D"):
                        token = token[2:]
                    # Remove any stray soft-break artifacts
                    token = token.replace("=\r\n", "").replace("=\n", "")
                    break
            if token:
                break
        if not token:
            time.sleep(2)

    assert token, "Reset token not found in MailHog messages"
    # Use token to reset password
    new_pw = "NewP@ssw0rd123"
    r = http.post(
        f"{base_url}/password/reset",
        json={"token": token, "password": new_pw},
        timeout=20,
    )
    assert r.status_code == 200, r.text

    # Verify we can login with the new password
    r = http.post(
        f"{base_url}/user/signin",
        json={"email": user_credentials["email"], "password": new_pw},
        timeout=20,
    )
    assert r.status_code == 200, r.text
    assert r.json().get("token"), "No token on login after password reset"
