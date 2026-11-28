"""يُشغَّل بعد `flutter create --platforms=ios` لإضافة وصف Face ID المطلوب من آبل."""
import pathlib
import sys

plist = pathlib.Path("ios/Runner/Info.plist")
if not plist.exists():
    sys.exit("ios/Runner/Info.plist غير موجود: شغّل flutter create أولاً")

text = plist.read_text(encoding="utf-8")
key = "NSFaceIDUsageDescription"
if key not in text:
    entry = f"\t<key>{key}</key>\n\t<string>نستخدم بصمة الوجه لتسجيل دخولك بسرعة وأمان.</string>\n"
    text = text.replace("</dict>\n</plist>", entry + "</dict>\n</plist>", 1)
    plist.write_text(text, encoding="utf-8")
name = "Mizan"
import re
text = plist.read_text(encoding="utf-8")
text = re.sub(r"(<key>CFBundleDisplayName</key>\s*<string>)[^<]*(</string>)", r"\g<1>" + name + r"\g<2>", text)
plist.write_text(text, encoding="utf-8")
print("تمت إضافة", key)
