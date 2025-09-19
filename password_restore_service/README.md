# Password Restore Service

A small Haskell (Scotty) microservice that handles password reset flows.

- Listens on port 3002 inside Docker
- Exposed via Caddy at `/password/*` (e.g., `/password/forgotpassword`)

## Quick start (Docker)

```bash
cd Project
docker-compose up --build -d
```

After the stack is up:
- MailHog UI: http://localhost:8025
- Service via Caddy: http://localhost/password/hello

## Environment variables

Provided by `docker-compose` (see Project/.env):

- `DATABASE_URL` (e.g., postgres://USER:PASS@db:5432/DB)
- `JWT_SECRET_KEY`
- `SMTP_HOST` (e.g., `mailhog` in docker)
- `SMTP_PORT` (e.g., `1025`)
- `SMTP_USERNAME`
- `SMTP_PASSWORD`
- `APP_DOMAIN` (e.g., `localhost`)
- `RESET_LINK_PATH` (e.g., `/reset-password`)

## API

- `GET /password/hello` — health/sample
- `POST /password/forgotpassword`
  - body: `{ "email": "user@example.com" }`
  - effect: generates a short-lived token and sends email
- `POST /password/reset`
  - body: `{ "token": "...", "password": "newPass123" }`
  - effect: validates token and updates hashed password

## Local development (Stack)

Requires PostgreSQL and SMTP reachable and the env vars set.

```bash
cd Project/password_restore_service
stack setup
stack build
# Run with environment variables exported in your shell
stack run
```

The service will bind to `:3002`.
