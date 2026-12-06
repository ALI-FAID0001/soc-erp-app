"""يُشغَّل بعد `flutter create` لضبط مشروع أندرويد: الصلاحيات، الحد الأدنى للإصدار، وMainActivity."""
import pathlib
import re
import sys

root = pathlib.Path("android/app")
if not root.exists():
    sys.exit("android/app غير موجود: شغّل flutter create أولاً")

# 1) الصلاحيات واسم التطبيق
manifest = root / "src/main/AndroidManifest.xml"
text = manifest.read_text(encoding="utf-8")
permissions = [
    "android.permission.INTERNET",
    "android.permission.ACCESS_NETWORK_STATE",
    "android.permission.USE_BIOMETRIC",
    "android.permission.USE_FINGERPRINT",
]
lines = "".join(f'    <uses-permission android:name="{p}"/>\n' for p in permissions if p not in text)
text = re.sub(r"(\n)([ \t]*)<application", lambda m: "\n" + lines + m.group(2) + "<application", text, count=1)
text = re.sub(r'android:label="[^"]*"', 'android:label="ميزان"', text, count=1)
if "android:allowBackup" in text:
    text = re.sub(r'android:allowBackup="[^"]*"', 'android:allowBackup="false"', text, count=1)
else:
    text = text.replace("<application", '<application android:allowBackup="false"', 1)
# تعطيل Impeller: يتعثر على بعض أجهزة هواوي، والمحرك التقليدي (Skia) أكثر استقرارًا هناك.
if "EnableImpeller" not in text:
    text = re.sub(r"(<application[^>]*>)", r'\1\n        <meta-data android:name="io.flutter.embedding.android.EnableImpeller" android:value="false"/>', text, count=1)
manifest.write_text(text, encoding="utf-8")

# 2) الحد الأدنى لإصدار أندرويد (التخزين الآمن والبصمة تحتاج 23)
for name in ("build.gradle", "build.gradle.kts"):
    gradle = root / name
    if gradle.exists():
        content = gradle.read_text(encoding="utf-8")
        replacement = "minSdk = 23" if name.endswith(".kts") else "minSdkVersion 23"
        content = re.sub(r"minSdk(?:Version)?\s*=?\s*flutter\.minSdkVersion", replacement, content)
        gradle.write_text(content, encoding="utf-8")

# 3) MainActivity من نوع FlutterFragmentActivity (مطلوب للبصمة)
kotlin_dir = root / "src/main/kotlin"
activities = list(kotlin_dir.rglob("MainActivity.kt"))
if not activities:
    sys.exit("MainActivity.kt غير موجود")
activity = activities[0]
package_line = next(l for l in activity.read_text(encoding="utf-8").splitlines() if l.startswith("package "))
activity.write_text(
    package_line
    + """

import android.os.Bundle
import android.view.WindowManager
import io.flutter.embedding.android.FlutterFragmentActivity

class MainActivity : FlutterFragmentActivity() {
    // يمنع لقطات الشاشة ويخفي المحتوى في قائمة التطبيقات الأخيرة
    private val secureScreen = true

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (secureScreen) {
            window.setFlags(WindowManager.LayoutParams.FLAG_SECURE, WindowManager.LayoutParams.FLAG_SECURE)
        }
    }
}
""",
    encoding="utf-8",
)
print("Android project prepared")
