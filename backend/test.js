// Run: node test.js   (in-memory Postgres via pg-mem, no database needed)
const assert = require("assert");
const { newDb } = require("pg-mem");
const { createApp, init } = require("./server");
(async () => {
const { Pool } = newDb().adapters.createPg();
const pool = new Pool();
await init(pool);
const srv = createApp(pool).listen(0, async () => {
  const base = "http://127.0.0.1:" + srv.address().port;
  const call = async (m, p, body, tok) => {
    const r = await fetch(base + p, { method: m, headers: { "Content-Type": "application/json", ...(tok ? { Authorization: "Bearer " + tok } : {}) }, body: body ? JSON.stringify(body) : undefined });
    return { s: r.status, j: await r.json() };
  };
  try {
    assert.equal((await call("POST", "/api/register", { username: "Ama K", password: "short" })).s, 400);
    assert.equal((await call("POST", "/api/register", { username: "Ama K", password: "secret12" })).s, 200);
    assert.equal((await call("POST", "/api/register", { username: "ama k", password: "secret12" })).s, 409);
    assert.equal((await call("POST", "/api/login", { username: "Ama K", password: "nope" })).s, 401);
    const login = await call("POST", "/api/login", { username: "ama k", password: "secret12" });
    assert.equal(login.s, 200);
    const tok = login.j.token;
    assert.equal((await call("GET", "/api/save", null, tok)).s, 404);
    assert.equal((await call("PUT", "/api/save", { save: "not json" }, tok)).s, 400);
    assert.equal((await call("PUT", "/api/save", { save: '{"qubits":42}' })).s, 401);
    assert.equal((await call("PUT", "/api/save", { save: '{"qubits":42}' }, tok)).s, 200);
    const got = await call("GET", "/api/save", null, tok);
    assert.equal(JSON.parse(got.j.save).qubits, 42);
    assert.equal((await call("GET", "/api/save", null, tok + "x")).s, 401);
    for (let i = 0; i < 8; i++) await call("POST", "/api/login", { username: "Ama K", password: "bad" });
    assert.equal((await call("POST", "/api/login", { username: "Ama K", password: "secret12" })).s, 429);
    assert.equal((await call("DELETE", "/api/account", null, tok)).s, 200);
    assert.equal((await call("GET", "/api/save", null, tok)).s, 401);
    assert.equal((await call("GET", "/api/health")).s, 200);
    console.log("all backend tests passed");
  } catch (e) { console.error("FAILED", e.message); process.exitCode = 1; }
  srv.close();
});
})();
