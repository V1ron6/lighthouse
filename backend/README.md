# Lighthouse backend (optional)

Cloud backup for Lighthouse saves. The game is fully offline; it only calls this server when the
player presses **Back up now** or **Restore** on the Account screen.

Storage is Postgres (Neon). Tables (`lh_users`, `lh_saves`, `lh_meta`) are created on first start; the `lh_` prefix lets it share a Neon database with other apps.

```
cd backend
npm install
DATABASE_URL="postgresql://...neon.tech/neondb?sslmode=require" npm start   # :8787
npm test           # API tests against an in-memory Postgres, no database needed
```

Env: `DATABASE_URL` (required), `PORT` (8787), `TOKEN_SECRET` (optional; else one is generated once and kept in the `lh_meta` table).

Render: Web Service, root directory `backend`, build `npm install`, start `npm start`, env `DATABASE_URL`.

Endpoints: `POST /api/register`, `POST /api/login`, `PUT|GET /api/save`, `DELETE /api/account`, `GET /api/health`.
Passwords: scrypt + per-user salt. Tokens: HMAC-signed, 7 days. Saves: one row per user, max 2 MB.
Login throttle: 8 failures / 10 min per IP + username.

Deploy behind HTTPS (the password is sent in the request body). In the game, open
Title > Account and enter the server address, e.g. `https://lighthouse-backup.example.com`.
