"""Ajusta o projeto Android gerado pelo flutter create para a TV
(Android TV e Fire TV): ícone na tela inicial da TV (banner), paisagem,
sem exigir tela de toque, internet e SDKs."""
import pathlib, re, shutil

root = pathlib.Path("android")

mf = root / "app/src/main/AndroidManifest.xml"
t = mf.read_text()
assert "<application" in t, "manifest sem <application>"
t = t.replace(
    "<application",
    '<uses-permission android:name="android.permission.INTERNET"/>\n'
    '    <uses-feature android:name="android.software.leanback" android:required="false"/>\n'
    '    <uses-feature android:name="android.hardware.touchscreen" android:required="false"/>\n'
    "    <application",
    1,
)
t = re.sub(r'android:label="[^"]*"', 'android:label="Mundo do Guel"\n        android:banner="@drawable/banner"', t, count=1)
t, n = re.subn(r'android:name="\.MainActivity"', 'android:name=".MainActivity"\n            android:screenOrientation="sensorLandscape"', t, count=1)
assert n == 1, "MainActivity não encontrada"
t, n = re.subn(
    r'(<category android:name="android.intent.category.LAUNCHER"\s*/>)',
    r'\1\n                <category android:name="android.intent.category.LEANBACK_LAUNCHER"/>',
    t, count=1,
)
assert n == 1, "categoria LAUNCHER não encontrada"
mf.write_text(t)

for pasta in ["drawable", "drawable-xhdpi"]:
    p = root / "app/src/main/res" / pasta
    p.mkdir(parents=True, exist_ok=True)
    shutil.copy("tool/banner.png", p / "banner.png")

bg = root / "app/build.gradle"
t = bg.read_text()
t, n = re.subn(r"minSdk\s*=?\s*flutter\.minSdkVersion", "minSdk = 23", t)
assert n == 1, "minSdk não encontrado"
t, n = re.subn(r"compileSdk\s*=?\s*flutter\.compileSdkVersion", "compileSdk = 35", t)
assert n == 1, "compileSdk não encontrado"
bg.write_text(t)
print("Patch Android (TV) aplicado com sucesso")
