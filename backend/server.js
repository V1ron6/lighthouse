// Lighthouse optional cloud backup. Accounts + one save per user, stored in Postgres (Neon).
// The game never needs this to play; it only talks to it when the player presses Back up / Restore.
//
//   POST /api/register  {username, password}        -> {ok}
//   POST /api/login     {username, password}        -> {ok, token, expires}
//   PUT  /api/save      {save: "<json text>"}       -> {ok, updated}     (Bearer token)
//   GET  /api/save                                  -> {ok, save, updated}
//   DELETE /api/account                             -> {ok}              (Bearer token)
//
// Env: DATABASE_URL (Neon connection string, required), PORT, TOKEN_SECRET (optional; otherwise
// one is generated once and kept in the database).
// Passwords are stored as scrypt hashes with a per-user salt. Tokens are HMAC-signed, stateless.
// Serve it behind HTTPS (Render, Fly, Caddy...). The password travels in the request body.

const express = require("express");
const crypto = require("crypto");

const PORT = Number(process.env.PORT || 8787);
const TOKEN_TTL_MS = 1000 * 60 * 60 * 24 * 7;
const MAX_SAVE_BYTES = 2 * 1024 * 1024;
const NAME_MAX = 16;

// Same rules as the game's clean_name(): letters, digits, space . - _ ; at most 16 chars.
function cleanName(raw) {
  if (typeof raw !== "string") return "";
  return raw.replace(/[^A-Za-z0-9 ._-]/g, "").trim().slice(0, NAME_MAX);
}
const keyOf = (name) => name.toLowerCase();

function hashPassword(password, salt) {
  return crypto.scryptSync(password, salt, 64).toString("hex");
}
function sameHex(a, b) {
  const x = Buffer.from(a, "hex"), y = Buffer.from(b, "hex");
  return x.length === y.length && crypto.timingSafeEqual(x, y);
}

let SECRET = process.env.TOKEN_SECRET || "";

function makeToken(key) {
  const expires = Date.now() + TOKEN_TTL_MS;
  const body = Buffer.from(JSON.stringify({ u: key, e: expires })).toString("base64url");
  const mac = crypto.createHmac("sha256", SECRET).update(body).digest("base64url");
  return { token: body + "." + mac, expires };
}
function readToken(token) {
  if (typeof token !== "string" || !token.includes(".")) return null;
  const [body, mac] = token.split(".");
  const want = crypto.createHmac("sha256", SECRET).update(body).digest("base64url");
  if (mac.length !== want.length || !crypto.timingSafeEqual(Buffer.from(mac), Buffer.from(want))) return null;
  try {
    const data = JSON.parse(Buffer.from(body, "base64url").toString());
    return data.e > Date.now() ? data.u : null;
  } catch { return null; }
}

// Very small login throttle: 8 failures per 10 minutes per (ip, user).
const fails = new Map();
function throttled(id) {
  const now = Date.now();
  const list = (fails.get(id) || []).filter((t) => now - t < 600000);
  fails.set(id, list);
  return list.length >= 8;
}
function noteFail(id) { fails.set(id, [...(fails.get(id) || []), Date.now()]); }

function createApp(pool) {
  const app = express();
  app.disable("x-powered-by");
  app.use(express.json({ limit: MAX_SAVE_BYTES + 4096 }));
  const wrap = (fn) => (req, res, next) => Promise.resolve(fn(req, res, next)).catch(next);

  const auth = wrap(async (req, res, next) => {
    const header = req.get("Authorization") || "";
    const key = readToken(header.startsWith("Bearer ") ? header.slice(7) : "");
    if (key) {
      const r = await pool.query("SELECT 1 FROM lh_users WHERE key = $1", [key]);
      if (r.rowCount) { req.userKey = key; return next(); }
    }
    res.status(401).json({ error: "Please sign in again." });
  });

  app.get("/api/health", wrap(async (_req, res) => {
    await pool.query("SELECT 1");
    res.json({ ok: true, name: "lighthouse-backend" });
  }));

  app.post("/api/register", wrap(async (req, res) => {
    const name = cleanName(req.body && req.body.username);
    const password = req.body && req.body.password;
    if (!name) return res.status(400).json({ error: "Enter a username with letters or numbers." });
    if (typeof password !== "string" || password.length < 6 || password.length > 128)
      return res.status(400).json({ error: "Cloud passwords need at least 6 characters." });
    const salt = crypto.randomBytes(16).toString("hex");
    const taken = { error: "That username is taken on this server." };
    if ((await pool.query("SELECT 1 FROM lh_users WHERE key = $1", [keyOf(name)])).rowCount)
      return res.status(409).json(taken);
    try {
      await pool.query(
        "INSERT INTO lh_users (key, name, salt, hash, created) VALUES ($1,$2,$3,$4,$5)",
        [keyOf(name), name, salt, hashPassword(password, salt), Date.now()]);
    } catch (e) {
      if (e && e.code === "23505") return res.status(409).json(taken); // lost a race
      throw e;
    }
    res.json({ ok: true });
  }));

  app.post("/api/login", wrap(async (req, res) => {
    const name = cleanName(req.body && req.body.username);
    const password = req.body && req.body.password;
    const id = req.ip + "|" + keyOf(name);
    if (throttled(id)) return res.status(429).json({ error: "Too many tries. Wait ten minutes." });
    const r = await pool.query("SELECT salt, hash FROM lh_users WHERE key = $1", [keyOf(name)]);
    const user = r.rows[0];
    const ok = user && typeof password === "string" && sameHex(user.hash, hashPassword(password, user.salt));
    if (!ok) { noteFail(id); return res.status(401).json({ error: "Wrong username or password." }); }
    const { token, expires } = makeToken(keyOf(name));
    res.json({ ok: true, token, expires });
  }));

  app.put("/api/save", auth, wrap(async (req, res) => {
    const text = req.body && req.body.save;
    if (typeof text !== "string" || text.length === 0 || Buffer.byteLength(text) > MAX_SAVE_BYTES)
      return res.status(400).json({ error: "Save is missing or too large." });
    try { if (typeof JSON.parse(text) !== "object") throw new Error(); }
    catch { return res.status(400).json({ error: "That is not a Lighthouse save." }); }
    const updated = Date.now();
    await pool.query(
      "INSERT INTO lh_saves (key, updated, save) VALUES ($1,$2,$3) ON CONFLICT (key) DO UPDATE SET updated = $2, save = $3",
      [req.userKey, updated, text]);
    res.json({ ok: true, updated });
  }));

  app.get("/api/save", auth, wrap(async (req, res) => {
    const r = await pool.query("SELECT updated, save FROM lh_saves WHERE key = $1", [req.userKey]);
    if (!r.rowCount) return res.status(404).json({ error: "No backup on the server yet." });
    res.json({ ok: true, updated: Number(r.rows[0].updated), save: r.rows[0].save });
  }));

  app.delete("/api/account", auth, wrap(async (req, res) => {
    await pool.query("DELETE FROM lh_saves WHERE key = $1", [req.userKey]);
    await pool.query("DELETE FROM lh_users WHERE key = $1", [req.userKey]);
    res.json({ ok: true });
  }));

  app.use((err, _req, res, _next) => {
    if (err.status !== 413) console.error(err);
    res.status(err.status || 500).json({ error: err.status === 413 ? "Save is too large." : "Server error." });
  });
  return app;
}

// Creates the tables if needed and settles the token secret (env wins, else one kept in the DB).
async function init(pool) {
  await pool.query("CREATE TABLE IF NOT EXISTS lh_users (key TEXT PRIMARY KEY, name TEXT NOT NULL, salt TEXT NOT NULL, hash TEXT NOT NULL, created BIGINT NOT NULL)");
  await pool.query("CREATE TABLE IF NOT EXISTS lh_saves (key TEXT PRIMARY KEY, updated BIGINT NOT NULL, save TEXT NOT NULL)");
  await pool.query("CREATE TABLE IF NOT EXISTS lh_meta (k TEXT PRIMARY KEY, v TEXT NOT NULL)");
  if (!SECRET) {
    await pool.query("INSERT INTO lh_meta (k, v) VALUES ('secret', $1) ON CONFLICT (k) DO NOTHING", [crypto.randomBytes(32).toString("hex")]);
    SECRET = (await pool.query("SELECT v FROM lh_meta WHERE k = 'secret'")).rows[0].v;
  }
}

if (require.main === module) {
  if (!process.env.DATABASE_URL) { console.error("Set DATABASE_URL to your Neon connection string."); process.exit(1); }
  const { Pool } = require("pg");
  const pool = new Pool({ connectionString: process.env.DATABASE_URL, max: 5 });
  init(pool).then(() => createApp(pool).listen(PORT, () => console.log("Lighthouse backend on :" + PORT)))
    .catch((e) => { console.error("Startup failed:", e.message); process.exit(1); });
}
module.exports = { createApp, init };
