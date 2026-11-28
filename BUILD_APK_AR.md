# كيف تحصل على ملف APK (بدون تثبيت Flutter)

البناء يتم على خوادم GitHub المجانية. تحتاج حساب GitHub مجاني وحاسوب (أسهل) لرفع الملفات مرة واحدة.

## الخطوات

1. أنشئ حسابًا على https://github.com ثم اضغط **New repository**، سمّه `soc-erp-app` واجعله **Private**.
2. افتح المستودع الجديد واضغط **uploading an existing file**.
3. فك ضغط `soc_erp_app.zip` على الحاسوب، ثم اسحب **كل محتويات** المجلد (بما فيها مجلد `.github` المخفي) إلى صفحة الرفع واضغط **Commit changes**.
   - إن لم يظهر المجلد المخفي `.github`، أظهر الملفات المخفية في ويندوز (عرض ← إظهار ← العناصر المخفية).
   - بديل: أنشئ الملف يدويًا من GitHub: **Add file ← Create new file**، اكتب الاسم `.github/workflows/build-apk.yml` والصق محتوى الملف الموجود في المشروع.
4. ادخل تبويب **Actions** ← اختر **Build APK** من القائمة اليسرى ← **Run workflow** ← **Run workflow**.
5. انتظر نحو 8–15 دقيقة حتى تظهر علامة ✅ خضراء.
6. افتح عملية البناء، وفي أسفل الصفحة قسم **Artifacts** نزّل `soc-erp-apk` (ملف zip فيه `app-release.apk`).
7. انقل `app-release.apk` إلى الهاتف وافتحه. إن طلب الهاتف ذلك فعّل **السماح بالتثبيت من هذا المصدر**.

## بيانات الدخول التجريبية
- رقم الموظف: `1001`
- كلمة المرور: `123456`

## إن فشل البناء (❌ حمراء)
افتح الخطوة الحمراء (غالبًا **Build release APK** أو **Generate database code**) وانسخ آخر 40 سطرًا من الخطأ وأرسلها لي لأصلحه.
الكود لم يُجرَّب على جهاز حقيقي بعد، فالمتوقع أن تظهر أخطاء صغيرة في أول مرة.

## خيارات في الكود
- منع لقطات الشاشة: في `tools/prepare_android.py` غيّر `secureScreen = false` إلى `true` قبل الرفع.
- الاتصال بسيرفر حقيقي: عدّل في ملف `.github/workflows/build-apk.yml` الأمر الأخير إلى
  `flutter build apk --release --dart-define=USE_MOCK_DATA=false --dart-define=API_BASE_URL=https://عنوان-السيرفر/api`
