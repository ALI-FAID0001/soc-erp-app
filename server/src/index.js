// خادم ميزان: يحفظ الحسابات (كلمة المرور مجزّأة بـ scrypt) والملف الشخصي وأيام الحضور.
// حساب الراتب يتم داخل التطبيق بنفس المعادلات، والخادم يزامن البيانات بين أجهزة المستخدم.
import crypto from "node:crypto";
import { promisify } from "node:util";
import express from "express";
import helmet from "helmet";
import rateLimit from "express-rate-limit";
import jwt from "jsonwebtoken";
import pg from "pg";

const scrypt = promisify(crypto.scrypt);

const {
  DATABASE_URL,
  JWT_SECRET,
  ADMIN_KEY,
  PORT = "8080",
  PGSSL = "auto",
} = process.env;

if (!DATABASE_URL) throw new Error("DATABASE_URL is required");
if (!JWT_SECRET || JWT_SECRET.length < 32) throw new Error("JWT_SECRET (32+ chars) is required");

const useSsl = PGSSL === "true" || (PGSSL === "auto" && /sslmode=require|neon\.tech|supabase|render\.com/.test(DATABASE_URL));
export const pool = new pg.Pool({
  connectionString: DATABASE_URL,
  max: 10,
  ssl: useSsl ? { rejectUnauthorized: false } : undefined,
});

export async function migrate() {
  await pool.query(`
    CREATE TABLE IF NOT EXISTS accounts (
      employee_id  TEXT PRIMARY KEY,
      password_hash TEXT NOT NULL,
      profile      JSONB NOT NULL,
      version      BIGINT NOT NULL,
      fails        INT NOT NULL DEFAULT 0,
      locked_until TIMESTAMPTZ,
      created_at   TIMESTAMPTZ NOT NULL DEFAULT now()
    );
    CREATE TABLE IF NOT EXISTS attendance (
      employee_id TEXT NOT NULL REFERENCES accounts(employee_id) ON DELETE CASCADE,
      ym          TEXT NOT NULL,
      data        JSONB NOT NULL,
      PRIMARY KEY (employee_id, ym)
    );
  `);
}

// ---------- أدوات ----------
async function hashPassword(pw) {
  const salt = crypto.randomBytes(16);
  const key = await scrypt(pw, salt, 64);
  return `scrypt$${salt.toString("base64")}$${key.toString("base64")}`;
}

async function verifyPassword(pw, stored) {
  const [alg, s, k] = String(stored).split("$");
  if (alg !== "scrypt") return false;
  const key = await scrypt(pw, Buffer.from(s, "base64"), 64);
  const expected = Buffer.from(k, "base64");
  return key.length === expected.length && crypto.timingSafeEqual(key, expected);
}

const DUMMY_HASH = await hashPassword("dummy-password-for-timing");

const validId = (id) => typeof id === "string" && /^[A-Za-z0-9_-]{1,20}$/.test(id);
const validPassword = (p) =>
  typeof p === "string" && p.length >= 8 && p.length <= 128 && /[A-Za-z؀-ۿ]/.test(p) && /[0-9]/.test(p);
const validMonth = (m, y) => Number.isInteger(m) && m >= 1 && m <= 12 && Number.isInteger(y) && y >= 2000 && y <= 2100;

function validProfile(p, id) {
  return p && typeof p === "object" && !Array.isArray(p) && String(p.employee_id) === id;
}

const nowVersion = () => Date.now();
const sign = (id) => jwt.sign({ sub: id }, JWT_SECRET, { expiresIn: "30d" });

function auth(req, res, next) {
  const h = req.headers.authorization || "";
  if (!h.startsWith("Bearer ")) return res.status(401).json({ error: "unauthorized" });
  try {
    req.employeeId = jwt.verify(h.slice(7), JWT_SECRET, { algorithms: ["HS256"] }).sub;
    next();
  } catch {
    res.status(401).json({ error: "unauthorized" });
  }
}

const wrap = (fn) => (req, res) => fn(req, res).catch((e) => {
  console.error(e);
  res.status(500).json({ error: "server_error" });
});

// ---------- التطبيق ----------
export const app = express();
app.set("trust proxy", 1);
app.disable("x-powered-by");
app.use(helmet());
app.use(express.json({ limit: "3mb" }));
app.use(rateLimit({ windowMs: 60_000, limit: 120, standardHeaders: true, legacyHeaders: false }));

const authLimiter = rateLimit({ windowMs: 15 * 60_000, limit: 40, standardHeaders: true, legacyHeaders: false });
const registerLimiter = rateLimit({ windowMs: 60 * 60_000, limit: 20, standardHeaders: true, legacyHeaders: false });

app.get("/health", (_req, res) => res.json({ ok: true }));

app.post("/auth/register", registerLimiter, wrap(async (req, res) => {
  const { employee_id: id, password, profile } = req.body || {};
  if (!validId(id)) return res.status(400).json({ error: "invalid_employee_id" });
  if (!validPassword(password)) return res.status(400).json({ error: "weak_password" });
  if (!validProfile(profile, id)) return res.status(400).json({ error: "invalid_profile" });
  const hash = await hashPassword(password);
  const r = await pool.query(
    "INSERT INTO accounts (employee_id, password_hash, profile, version) VALUES ($1,$2,$3,$4) ON CONFLICT DO NOTHING",
    [id, hash, profile, nowVersion()],
  );
  if (r.rowCount === 0) return res.status(409).json({ error: "account_exists" });
  res.status(201).json({ ok: true });
}));

app.post("/auth/login", authLimiter, wrap(async (req, res) => {
  const { employee_id: id, password } = req.body || {};
  if (!validId(id) || typeof password !== "string" || password.length > 128) return res.status(401).json({ error: "invalid_credentials" });
  const { rows } = await pool.query("SELECT password_hash, fails, locked_until FROM accounts WHERE employee_id=$1", [id]);
  const acct = rows[0];
  if (acct?.locked_until && acct.locked_until > new Date()) return res.status(429).json({ error: "locked" });
  const ok = await verifyPassword(password, acct ? acct.password_hash : DUMMY_HASH);
  if (!acct || !ok) {
    if (acct) {
      const fails = acct.fails + 1;
      const minutes = fails >= 5 ? Math.min(60, 2 ** Math.min(6, fails - 5)) : 0;
      await pool.query(
        "UPDATE accounts SET fails=$2, locked_until = CASE WHEN $3 > 0 THEN now() + ($3 || ' minutes')::interval ELSE NULL END WHERE employee_id=$1",
        [id, fails, minutes],
      );
    }
    return res.status(401).json({ error: "invalid_credentials" });
  }
  await pool.query("UPDATE accounts SET fails=0, locked_until=NULL WHERE employee_id=$1", [id]);
  res.json({ token: sign(id) });
}));

app.post("/auth/change-password", authLimiter, auth, wrap(async (req, res) => {
  const { current_password: cur, new_password: next } = req.body || {};
  if (!validPassword(next)) return res.status(400).json({ error: "weak_password" });
  const { rows } = await pool.query("SELECT password_hash FROM accounts WHERE employee_id=$1", [req.employeeId]);
  if (!rows[0] || typeof cur !== "string" || !(await verifyPassword(cur, rows[0].password_hash))) {
    return res.status(401).json({ error: "invalid_credentials" });
  }
  await pool.query("UPDATE accounts SET password_hash=$2 WHERE employee_id=$1", [req.employeeId, await hashPassword(next)]);
  res.json({ ok: true });
}));

app.get("/account", auth, wrap(async (req, res) => {
  const a = await pool.query("SELECT profile, version FROM accounts WHERE employee_id=$1", [req.employeeId]);
  if (!a.rows[0]) return res.status(404).json({ error: "not_found" });
  const m = await pool.query("SELECT ym, data FROM attendance WHERE employee_id=$1", [req.employeeId]);
  const months = {};
  for (const r of m.rows) months[r.ym] = r.data;
  res.json({ profile: a.rows[0].profile, version: Number(a.rows[0].version), months });
}));

app.put("/account/profile", auth, wrap(async (req, res) => {
  const profile = req.body?.profile;
  if (!validProfile(profile, req.employeeId)) return res.status(400).json({ error: "invalid_profile" });
  await pool.query("UPDATE accounts SET profile=$2, version=$3 WHERE employee_id=$1", [req.employeeId, profile, nowVersion()]);
  res.json({ ok: true });
}));

app.put("/account/attendance", auth, wrap(async (req, res) => {
  const month = Number(req.query.month), year = Number(req.query.year);
  if (!validMonth(month, year)) return res.status(400).json({ error: "invalid_month" });
  const data = req.body;
  if (!data || typeof data !== "object" || Array.isArray(data)) return res.status(400).json({ error: "invalid_data" });
  const ym = `${year}-${String(month).padStart(2, "0")}`;
  const client = await pool.connect();
  try {
    await client.query("BEGIN");
    await client.query(
      "INSERT INTO attendance (employee_id, ym, data) VALUES ($1,$2,$3) ON CONFLICT (employee_id, ym) DO UPDATE SET data=EXCLUDED.data",
      [req.employeeId, ym, data],
    );
    await client.query("UPDATE accounts SET version=$2 WHERE employee_id=$1", [req.employeeId, nowVersion()]);
    await client.query("COMMIT");
  } catch (e) {
    await client.query("ROLLBACK");
    throw e;
  } finally {
    client.release();
  }
  res.json({ ok: true });
}));

// إعادة تعيين كلمة المرور من الإدارة فقط (المفتاح سرّي ولا يوجد في التطبيق).
app.post("/admin/reset-password", authLimiter, wrap(async (req, res) => {
  const given = String(req.headers["x-admin-key"] || "");
  const ok = ADMIN_KEY && ADMIN_KEY.length >= 24 && given.length === ADMIN_KEY.length &&
    crypto.timingSafeEqual(Buffer.from(given), Buffer.from(ADMIN_KEY));
  if (!ok) return res.status(403).json({ error: "forbidden" });
  const { employee_id: id, new_password: pw } = req.body || {};
  if (!validId(id) || !validPassword(pw)) return res.status(400).json({ error: "invalid_input" });
  const r = await pool.query("UPDATE accounts SET password_hash=$2, fails=0, locked_until=NULL WHERE employee_id=$1", [id, await hashPassword(pw)]);
  if (r.rowCount === 0) return res.status(404).json({ error: "not_found" });
  res.json({ ok: true });
}));

app.use((_req, res) => res.status(404).json({ error: "not_found" }));

if (process.argv[1] && process.argv[1].endsWith("index.js")) {
  await migrate();
  app.listen(Number(PORT), () => console.log(`Mizan server listening on ${PORT}`));
}
