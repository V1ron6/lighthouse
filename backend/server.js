// Lighthouse optional cloud backup. Accounts + one save per user.
// The game never needs this to play; it only talks to it when the player presses Back up / Restore.
//
//   POST /api/register  {username, password}        -> {ok}
//   POST /api/login     {username, password}        -> {ok, token, expires}
//   PUT  /api/save      {save: "<json text>"}       -> {ok, updated}     (Bearer token)
//   GET  /api/save                                  -> {ok, save, updated}
//   DELETE /api/account                             -> {ok}              (Bearer token)
//
// Passwords are stored as scrypt hashes with a per-user salt. Tokens are HMAC-signed and
// stateless. Storage is plain JSON files under DATA_DIR (swap for a database if you outgrow it).
// Serve it behind HTTPS (Render, Fly, Caddy...). The password travels in the request body.

const express = require("express");
const crypto = require("crypto");
const fs = require("fs");
const path = require("path");

const PORT = Number(process.env.PORT || 8787);
const DATA_DIR = process.env.DATA_DIR || path.join(__dirname, "data");
const TOKEN_TTL_MS = 1000 * 60 * 60 * 24 * 7;
const MAX_SAVE_BYTES = 2 * 1024 * 1024;
const NAME_MAX = 16;

fs.mkdirSync(path.join(DATA_DIR, "saves"), { recursive: true });
const SECRET_FILE = path.join(DATA_DIR, "secret.key");
const SECRET = process.env.TOKEN_SECRET || (() => {
  if (!fs.existsSync(SECRET_FILE)) fs.writeFileSync(SECRET_FILE, crypto.randomBytes(32).toString("hex"), { mode: 0o600 });
  return fs.readFileSync(SECRET_FILE, "utf8").trim();
})();
const USERS_FILE = path.join(DATA_DIR, "users.json");

function loadUsers() {
  try { return JSON.parse(fs.readFileSync(USERS_FILE, "utf8")); } catch { return {}; }
}
function saveUsers(users) {
  const tmp = USERS_FILE + ".tmp";
  fs.writeFileSync(tmp, JSON.stringify(users));
  fs.renameSync(tmp, USERS_FILE);
}

// Same rules as the game's clean_name(): letters, digits, space . - _ ; at most 16 chars.
function cleanName(raw) {
  if (typeof raw !== "string") return "";
  return raw.replace(/[^A-Za-z0-9 ._-]/g, "").trim().slice(0, NAME_MAX);
}
const keyOf = (name) => name.toLowerCase();
const slug = (name) => keyOf(name).replace(/[^a-z0-9]/g, "_");

function hashPassword(password, salt) {
  return crypto.scryptSync(password, salt, 64).toString("hex");
}
function sameHex(a, b) {
  const x = Buffer.from(a, "hex"), y = Buffer.from(b, "hex");
  return x.length === y.length && crypto.timingSafeEqual(x, y);
}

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

const app = express();
app.disable("x-powered-by");
app.use(express.json({ limit: MAX_SAVE_BYTES + 4096 }));

function auth(req, res, next) {
  const header = req.get("Authorization") || "";
  const key = readToken(header.startsWith("Bearer ") ? header.slice(7) : "");
  if (!key || !loadUsers()[key]) return res.status(401).json({ error: "Please sign in again." });
  req.userKey = key;
  next();
}

app.get("/api/health", (_req, res) => res.json({ ok: true, name: "lighthouse-backend" }));

app.post("/api/register", (req, res) => {
  const name = cleanName(req.body && req.body.username);
  const password = req.body && req.body.password;
  if (!name) return res.status(400).json({ error: "Enter a username with letters or numbers." });
  if (typeof password !== "string" || password.length < 6 || password.length > 128)
    return res.status(400).json({ error: "Cloud passwords need at least 6 characters." });
  const users = loadUsers();
  if (users[keyOf(name)]) return res.status(409).json({ error: "That username is taken on this server." });
  const salt = crypto.randomBytes(16).toString("hex");
  users[keyOf(name)] = { name, salt, hash: hashPassword(password, salt), created: Date.now() };
  saveUsers(users);
  res.json({ ok: true });
});

app.post("/api/login", (req, res) => {
  const name = cleanName(req.body && req.body.username);
  const password = req.body && req.body.password;
  const id = req.ip + "|" + keyOf(name);
  if (throttled(id)) return res.status(429).json({ error: "Too many tries. Wait ten minutes." });
  const user = loadUsers()[keyOf(name)];
  const ok = user && typeof password === "string" && sameHex(user.hash, hashPassword(password, user.salt));
  if (!ok) { noteFail(id); return res.status(401).json({ error: "Wrong username or password." }); }
  const { token, expires } = makeToken(keyOf(name));
  res.json({ ok: true, token, expires });
});

const saveFile = (key) => path.join(DATA_DIR, "saves", slug(key) + ".json");

app.put("/api/save", auth, (req, res) => {
  const text = req.body && req.body.save;
  if (typeof text !== "string" || text.length === 0 || Buffer.byteLength(text) > MAX_SAVE_BYTES)
    return res.status(400).json({ error: "Save is missing or too large." });
  try { if (typeof JSON.parse(text) !== "object") throw new Error(); }
  catch { return res.status(400).json({ error: "That is not a Lighthouse save." }); }
  const updated = Date.now();
  fs.writeFileSync(saveFile(req.userKey), JSON.stringify({ updated, save: text }));
  res.json({ ok: true, updated });
});

app.get("/api/save", auth, (req, res) => {
  const file = saveFile(req.userKey);
  if (!fs.existsSync(file)) return res.status(404).json({ error: "No backup on the server yet." });
  const { updated, save } = JSON.parse(fs.readFileSync(file, "utf8"));
  res.json({ ok: true, updated, save });
});

app.delete("/api/account", auth, (req, res) => {
  const users = loadUsers();
  delete users[req.userKey];
  saveUsers(users);
  try { fs.unlinkSync(saveFile(req.userKey)); } catch {}
  res.json({ ok: true });
});

app.use((err, _req, res, _next) => {
  res.status(err.status || 500).json({ error: err.status === 413 ? "Save is too large." : "Server error." });
});

if (require.main === module) app.listen(PORT, () => console.log("Lighthouse backend on :" + PORT));
module.exports = app;
