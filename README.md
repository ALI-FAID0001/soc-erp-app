# ميزان (Mizan) — تطبيق المرتبات والحضور لموظفي شركة سرت للنفط

Flutter (أندرويد) + خادم Node.js/PostgreSQL اختياري.

- التطبيق: `lib/` — عربي/إنجليزي، فاتح/داكن، تسجيل حساب، ملف شخصي، حضور وحساب راتب وفق دليل المعدلات، قسيمة PDF.
- الخادم: `server/` — يحفظ الحسابات والبيانات لتظهر من أي جهاز. التفاصيل: [server/README_AR.md](server/README_AR.md).
- التوثيق الكامل: [docs/Mizan_Full_Documentation.pdf](docs/Mizan_Full_Documentation.pdf).
- البناء: GitHub Actions ينشر `Mizan.apk` في Releases. لربطه بالخادم أضف متغير المستودع `API_BASE_URL`، وبدونه يعمل التطبيق محليًا على الهاتف.
