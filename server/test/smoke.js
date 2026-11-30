// اختبار شامل للخادم (يتطلب DATABASE_URL وJWT_SECRET وADMIN_KEY).
import assert from "node:assert/strict";
const { app, migrate, pool } = await import("../src/index.js");
await migrate();
await pool.query("DELETE FROM accounts WHERE employee_id LIKE 'T%'");
const srv = app.listen(0);
const base = `http://127.0.0.1:${srv.address().port}`;
const call = async (method, path, body, headers = {}) => {
  const r = await fetch(base + path, { method, headers: { "content-type": "application/json", ...headers }, body: body ? JSON.stringify(body) : undefined });
  return { s: r.status, j: await r.json().catch(() => ({})) };
};
const profile = { employee_id: "T100", full_name_ar: "اختبار", photo_b64: "abc" };

assert.equal((await call("POST", "/auth/register", { employee_id: "T100", password: "short1", profile })).s, 400, "weak pw");
assert.equal((await call("POST", "/auth/register", { employee_id: "T100", password: "Passw0rd!", profile })).s, 201);
assert.equal((await call("POST", "/auth/register", { employee_id: "T100", password: "Passw0rd!", profile })).s, 409, "dup");
assert.equal((await call("POST", "/auth/register", { employee_id: "T101", password: "Passw0rd!", profile })).s, 400, "profile id mismatch");

const bad = await call("POST", "/auth/login", { employee_id: "T100", password: "wrong1234" });
assert.equal(bad.s, 401);
const unknown = await call("POST", "/auth/login", { employee_id: "T999", password: "wrong1234" });
assert.equal(unknown.s, 401);
const login = await call("POST", "/auth/login", { employee_id: "T100", password: "Passw0rd!" });
assert.equal(login.s, 200);
const H = { authorization: `Bearer ${login.j.token}` };

assert.equal((await call("GET", "/account")).s, 401, "no token");
assert.equal((await call("GET", "/account", null, { authorization: "Bearer x.y.z" })).s, 401, "bad token");
const acc = await call("GET", "/account", null, H);
assert.equal(acc.s, 200);
assert.equal(acc.j.profile.photo_b64, "abc");
const v1 = acc.j.version;

assert.equal((await call("PUT", "/account/attendance?month=11&year=2026", { entries: { 1: { code: "D" } } }, H)).s, 200);
assert.equal((await call("PUT", "/account/attendance?month=13&year=2026", {}, H)).s, 400);
const acc2 = await call("GET", "/account", null, H);
assert.deepEqual(acc2.j.months["2026-11"], { entries: { 1: { code: "D" } } });
assert.ok(acc2.j.version >= v1);

assert.equal((await call("PUT", "/account/profile", { profile: { ...profile, full_name_ar: "جديد" } }, H)).s, 200);
assert.equal((await call("PUT", "/account/profile", { profile: { employee_id: "T200" } }, H)).s, 400, "cannot write other id");
assert.equal((await call("GET", "/account", null, H)).j.profile.full_name_ar, "جديد");

assert.equal((await call("POST", "/auth/change-password", { current_password: "nope12345", new_password: "NewPass123" }, H)).s, 401);
assert.equal((await call("POST", "/auth/change-password", { current_password: "Passw0rd!", new_password: "NewPass123" }, H)).s, 200);
assert.equal((await call("POST", "/auth/login", { employee_id: "T100", password: "Passw0rd!" })).s, 401);
assert.equal((await call("POST", "/auth/login", { employee_id: "T100", password: "NewPass123" })).s, 200);

// القفل بعد 5 محاولات
for (let i = 0; i < 5; i++) await call("POST", "/auth/login", { employee_id: "T100", password: "bad" + i + "xxxxx" });
assert.equal((await call("POST", "/auth/login", { employee_id: "T100", password: "NewPass123" })).s, 429, "locked");

// إعادة التعيين من الإدارة
assert.equal((await call("POST", "/admin/reset-password", { employee_id: "T100", new_password: "Reset1234" })).s, 403);
const adm = { "x-admin-key": process.env.ADMIN_KEY };
assert.equal((await call("POST", "/admin/reset-password", { employee_id: "T100", new_password: "Reset1234" }, adm)).s, 200);
assert.equal((await call("POST", "/auth/login", { employee_id: "T100", password: "Reset1234" })).s, 200, "unlocked after reset");

// حقن SQL
assert.equal((await call("POST", "/auth/login", { employee_id: "x' OR '1'='1", password: "a" })).s, 401);

await pool.query("DELETE FROM accounts WHERE employee_id LIKE 'T%'");
console.log("ALL SERVER TESTS PASSED");
srv.close();
await pool.end();
