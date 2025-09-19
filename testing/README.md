# HTTP-level tests (pytest)

These tests exercise the REST API exposed by the app through Caddy.

- Default base URL: `http://localhost`
- Endpoints covered:
  - `POST /user/add-user`
  - `POST /user/signin`
  - `POST /text/emojify`
  - `GET /text/get-texts`
  - `DELETE /text/delete-text/:id`

Note: The backend expects the raw JWT in the `Authorization` header (no `Bearer` prefix).

## Setup

1. Ensure the stack is running:
   ```bash
   cd Project
   docker-compose up --build -d
   ```
2. Create a Python venv and install deps:
   ```bash
   python3 -m venv .venv
   . .venv/bin/activate
   pip install -r testing/requirements.txt
   ```

## Configuration

Optional environment variables:

- `BASE_URL` (default `http://localhost`) — change if you want to hit `js-server` directly or a different host.
- `TEST_USER_NAME`, `TEST_USER_EMAIL`, `TEST_USER_PASSWORD` — override the default generated test user.

You can export these vars or create a `.env` one level up (in `Project/`) which will be loaded automatically.

## Run tests

```bash
pytest -q testing
```
