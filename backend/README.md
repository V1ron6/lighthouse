# Lighthouse backend (optional)

Cloud backup for Lighthouse saves. The game is fully offline; it only calls this server when the
player presses **Back up now** or **Restore** on the Account screen.

```
cd backend
npm install
npm start          # http://localhost:8787
npm test           # self-contained API tests
```

Env: `PORT` (8787), `DATA_DIR` (./data), `TOKEN_SECRET` (auto-generated into data/secret.key).

Endpoints: `POST /api/register`, `POST /api/login`, `PUT|GET /api/save`, `DELETE /api/account`, `GET /api/health`.
Passwords: scrypt + per-user salt. Tokens: HMAC-signed, 7 days. Saves: one JSON per user, max 2 MB.
Login throttle: 8 failures / 10 min per IP + username.

Deploy behind HTTPS (the password is sent in the request body). In the game, open
Title > Account and enter the server address, e.g. `https://lighthouse-backup.example.com`.
