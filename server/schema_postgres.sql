-- قاعدة بيانات السيرفر (PostgreSQL 15+) لخدمة 10,000 موظف وأكثر.
-- التقدير: 10,000 موظف × 12 راتباً سنوياً = 120 ألف سجل راتب في السنة،
-- و~1.2 مليون بند (10 بنود لكل راتب)، و~3.6 مليون يوم تقويم سنوياً. حجم صغير لـ PostgreSQL.
-- تطبيق الجوال لا يتأثر بعدد المستخدمين: كل هاتف يحمل بيانات موظف واحد فقط.

CREATE TABLE employees (
  id             BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  employee_id    TEXT        NOT NULL UNIQUE,
  national_id    TEXT        NOT NULL DEFAULT '',
  full_name_ar   TEXT        NOT NULL,
  full_name_en   TEXT        NOT NULL,
  department     TEXT        NOT NULL,
  work_system    TEXT        NOT NULL,
  join_date      DATE        NOT NULL,
  photo_url      TEXT,
  password_hash  TEXT        NOT NULL,          -- argon2id أو bcrypt، لا تخزّن كلمة المرور نصاً
  failed_logins  INT         NOT NULL DEFAULT 0,
  locked_until   TIMESTAMPTZ,
  created_at     TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at     TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE UNIQUE INDEX employees_national_id_uq ON employees (national_id) WHERE national_id <> '';

CREATE TABLE salary_records (
  id                BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  employee_id       TEXT          NOT NULL REFERENCES employees (employee_id),
  payroll_version   TEXT          NOT NULL,
  month             SMALLINT      NOT NULL CHECK (month BETWEEN 1 AND 12),
  year              SMALLINT      NOT NULL,
  basic_salary      NUMERIC(12,3) NOT NULL,
  area_allowance    NUMERIC(12,3) NOT NULL,
  other_allowances  NUMERIC(12,3) NOT NULL,
  total_earnings    NUMERIC(12,3) NOT NULL,
  total_deductions  NUMERIC(12,3) NOT NULL,
  net_salary        NUMERIC(12,3) NOT NULL,
  created_at        TIMESTAMPTZ   NOT NULL DEFAULT now(),
  UNIQUE (employee_id, year, month)
);
-- آخر نسخة كشف لكل موظف (للتحقق السريع من payroll_version)
CREATE INDEX salary_employee_latest ON salary_records (employee_id, year DESC, month DESC);

CREATE TABLE earning_items (
  id               BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  salary_record_id BIGINT        NOT NULL REFERENCES salary_records (id) ON DELETE CASCADE,
  label_ar         TEXT          NOT NULL,
  label_en         TEXT          NOT NULL,
  amount           NUMERIC(12,3) NOT NULL
);
CREATE INDEX earning_items_salary ON earning_items (salary_record_id);

CREATE TABLE deduction_items (
  id               BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  salary_record_id BIGINT        NOT NULL REFERENCES salary_records (id) ON DELETE CASCADE,
  label_ar         TEXT          NOT NULL,
  label_en         TEXT          NOT NULL,
  percentage       NUMERIC(7,5),
  amount           NUMERIC(12,3) NOT NULL
);
CREATE INDEX deduction_items_salary ON deduction_items (salary_record_id);

-- تقسيم بحسب السنة: تبقى الاستعلامات سريعة وتسهل أرشفة السنوات القديمة.
CREATE TABLE calendar_days (
  employee_id     TEXT     NOT NULL,
  gregorian_date  DATE     NOT NULL,
  hijri_date      TEXT     NOT NULL,
  day_type        TEXT     NOT NULL CHECK (day_type IN ('shift','tDay','leave','holiday','normal')),
  PRIMARY KEY (employee_id, gregorian_date)
) PARTITION BY RANGE (gregorian_date);
CREATE TABLE calendar_days_2026 PARTITION OF calendar_days FOR VALUES FROM ('2026-01-01') TO ('2027-01-01');
CREATE TABLE calendar_days_2027 PARTITION OF calendar_days FOR VALUES FROM ('2027-01-01') TO ('2028-01-01');

CREATE TABLE notifications (
  id           BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  employee_id  TEXT        NOT NULL,            -- NULL غير مسموح؛ الإشعار العام يُنسخ لكل موظف أو يُربط بجدول مجموعات
  title_ar     TEXT        NOT NULL,
  title_en     TEXT        NOT NULL,
  body_ar      TEXT        NOT NULL,
  body_en      TEXT        NOT NULL,
  category     TEXT        NOT NULL CHECK (category IN ('salary','calendar','general')),
  created_at   TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX notifications_employee_recent ON notifications (employee_id, created_at DESC);

-- سجل الدخول والتدقيق
CREATE TABLE audit_log (
  id           BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  employee_id  TEXT,
  action       TEXT        NOT NULL,
  ip           INET,
  created_at   TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX audit_log_employee_time ON audit_log (employee_id, created_at DESC);
