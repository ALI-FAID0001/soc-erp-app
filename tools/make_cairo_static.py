"""يولّد نسخًا ثابتة من خط Cairo (أوزان 200-900) من الخط المتغيّر، ليُضمَّن في التطبيق بدل تنزيله وقت التشغيل."""
import pathlib
import sys

from fontTools.ttLib import TTFont
from fontTools.varLib import instancer

src, out = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
out.mkdir(parents=True, exist_ok=True)
weights = {200: "ExtraLight", 300: "Light", 400: "Regular", 500: "Medium", 600: "SemiBold", 700: "Bold", 800: "ExtraBold", 900: "Black"}
for w, name in weights.items():
    font = instancer.instantiateVariableFont(TTFont(str(src)), {"wght": w, "slnt": 0})
    target = out / f"Cairo-{name}.ttf"
    font.save(str(target))
    print(target, target.stat().st_size)
