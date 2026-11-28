# S.O.C ERP App — Flutter

> **للحصول على ملف APK:** اقرأ `BUILD_APK_AR.md` — البناء يتم تلقائيًا على GitHub دون تثبيت أي شيء.


## 🎭 وضع البيانات التجريبية (مفعّل افتراضيًا الآن)

التطبيق يعمل حاليًا **بدون أي سيرفر حقيقي** عبر `MockApiService` —
كل الشاشات ستعمل وتعرض بيانات مطابقة للتصاميم الأصلية فورًا.

**بيانات الدخول التجريبية:**
```
رقم الموظف : 1001
كلمة المرور : 123456
```

> في الوضع التجريبي لا يتطلب التطبيق اتصالاً بالإنترنت إطلاقًا.

### التبديل لسيرفر حقيقي لاحقًا
```bash
flutter run \
  --dart-define=USE_MOCK_DATA=false \
  --dart-define=API_BASE_URL=https://erp.sirteoil.ly/api
```
لن تحتاج لتعديل أي شاشة أو كود — كل الشاشات تتعامل مع الواجهة المجردة
`ApiService` فقط.

## التشغيل لأول مرة

```bash
flutter pub get

# توليد كود Drift (app_database.g.dart) — مطلوب كل مرة تُعدَّل فيها tables.dart
dart run build_runner build --delete-conflicting-outputs

flutter run
```

## قاعدة البيانات — Drift + SQLCipher

- الملف: `lib/core/database/app_database.dart` + `tables.dart`
- التشفير: مفتاح AES 256-بت يُنشأ تلقائيًا أول تشغيل ويُخزَّن في
  `flutter_secure_storage` (Keychain على iOS / Keystore على Android).
- **لا يوجد مكان في الكود يحتوي المفتاح كنص ثابت.**

## ما تم بناؤه — كل الشاشات مكتملة (لا يوجد Stub)

- **المصادقة**: `splash_screen.dart` (فحص جلسة + بصمة تلقائية) +
  `login_screen.dart` (كلمة مرور + بصمة + عرض تفعيل البصمة بعد أول نجاح)
- **الداشبورد**: بطاقة الموظف، تقويم مزدوج هجري/ميلادي، بانر الراتب الصافي،
  إحصائيات الأيام، شبكة وصول سريع (6 أزرار)، مركز إشعارات مصغّر، شارة حالة
  المزامنة (متصل/غير متصل/خطأ) مع Pull-to-refresh
- **الرواتب**: 3 تبويبات (إجمالي/إيرادات/استقطاعات) + تصدير PDF محلي بالكامل
- **التقويم**: Gregorian/Hijri toggle + 4 ألوان (وردية/T Days/إجازة/عطلة) +
  تفاصيل اليوم المحدد
- **الاستقطاعات**: تفصيل كامل + تنويه "الحسابات تتم محليًا (أوفلاين)"
- **التقارير**: Line Chart لاتجاه الراتب (12 شهر)، Pie Chart لتوزيع
  الاستقطاعات، ملخص سنوي
- **الملف الشخصي**: بيانات الموظف + ملخص الراتب من Drift مباشرة
- **الإشعارات**: قائمة كاملة + فلترة حسب الفئة + تعليم كمقروء
- **الإعدادات**: لغة AR/EN فعلية، بصمة (تتطلب توثيق هوية أولاً)، تغيير كلمة
  مرور، تفعيل/تعطيل إشعارات، تسجيل خروج مع Dialog تأكيد يمسح كل بيانات
  Drift المحلية

## قاعدة البيانات — خوارزمية المزامنة (Offline-First)

`domain/usecases/sync_payroll_usecase.dart`:
1. تحقق من الاتصال بالإنترنت
2. إن متصل: قارن `payrollVersion` المحلي بالبعيد
3. إن اختلفا: اجلب كل البيانات (راتب، تقويم، إشعارات) مرة واحدة وخزّنها محليًا
4. إن تطابقا: لا طلبات شبكة إضافية
5. إن غير متصل: تُعرض البيانات المخزّنة سابقًا فورًا، مع شارة "غير متصل"

الشاشات لا تتصل بالشبكة أبدًا مباشرة — فقط تقرأ من Drift عبر الـ Repositories.

## بنية المشروع

```
lib/
├── core/           (constants, theme, database, security, router)
├── data/           (models, datasources/remote, repositories)
├── domain/usecases (sync_payroll, login, change_password, export_pdf)
└── presentation/   (providers, auth, dashboard, salary, calendar,
                     deductions, reports, profile, settings, notifications, widgets)
```

## الخطوات التالية المقترحة (تحسينات وليست ميزات ناقصة)

1. تنفيذ `light_theme.dart` فعليًا إن أراد العميل دعم الوضع الفاتح
2. اختبارات وحدة لـ `sync_payroll_usecase.dart` و `login_usecase.dart`
3. ربط `flutter_local_notifications` بوصول push حقيقي من السيرفر
4. فلترة شهر/سنة صريحة في `reports_screen.dart` لفترات أبعد من 12 شهر

## تحديثات نوفمبر 2026
- خلفية متدرجة لكل الشاشات (`lib/core/widgets/app_backdrop.dart`)، وشريط تنقل زجاجي، وبطاقة حلقية لتوزيع الراتب في الرئيسية.
- الدخول بالبصمة أو Face ID: على iOS شغّل `python3 tools/prepare_ios.py` بعد `flutter create --platforms=ios .` لإضافة وصف Face ID.
- قيمة الساعة الأساسية (100%) لم تعد تُعرض في شاشة الحضور، وتبقى داخلياً في الحساب فقط.
- قاعدة السيرفر لـ 10,000 موظف فأكثر: `server/schema_postgres.sql`. قاعدة الهاتف تحمل موظفاً واحداً فلا تتأثر بعدد المستخدمين.
