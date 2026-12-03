#!/usr/bin/env bash
# Prepara el proyecto Flutter para compilar en Android (lo usa GitHub Actions).
# 1) Genera la carpeta android/ con `flutter create` sin tocar lib/ ni pubspec.yaml.
# 2) Agrega las dependencias en sus versiones estables vigentes.
# 3) Aplica la configuración de seguridad de Android.
set -euo pipefail

flutter create --org mx.eecp --project-name geb_movil --platforms android .
rm -f test/widget_test.dart

flutter pub add firebase_core firebase_auth cloud_firestore go_router local_auth

python3 - <<'PY'
import pathlib, re

# local_auth necesita FlutterFragmentActivity.
for p in pathlib.Path("android/app/src/main").rglob("MainActivity.kt"):
    t = p.read_text()
    t = t.replace("import io.flutter.embedding.android.FlutterActivity",
                  "import io.flutter.embedding.android.FlutterFragmentActivity")
    t = re.sub(r"class MainActivity\s*:\s*FlutterActivity\(\)", "class MainActivity : FlutterFragmentActivity()", t)
    p.write_text(t)

# SDK mínimo 29 (Android 10): versiones anteriores ya no reciben parches de seguridad.
g = pathlib.Path("android/app/build.gradle.kts")
t = g.read_text()
t = re.sub(r"minSdk\s*=\s*flutter\.minSdkVersion", "minSdk = 29", t)
# Firma de release con un certificado propio (no el de depuración) cuando hay almacén de claves.
firma = """    signingConfigs {
        create("release") {
            val almacen = System.getenv("GEB_KEYSTORE")
            if (almacen != null) {
                storeFile = file(almacen)
                storePassword = System.getenv("GEB_KEYSTORE_PASSWORD")
                keyAlias = "geb"
                keyPassword = System.getenv("GEB_KEYSTORE_PASSWORD")
            }
        }
    }

    buildTypes {"""
t = t.replace("    buildTypes {", firma, 1)
t = re.sub(r'signingConfig = signingConfigs\.getByName\("debug"\)',
           'signingConfig = if (System.getenv("GEB_KEYSTORE") != null) signingConfigs.getByName("release") else signingConfigs.getByName("debug")',
           t, count=1)
g.write_text(t)

# Manifiesto: permiso de biometría, sin respaldo de datos ni tráfico en claro.
m = pathlib.Path("android/app/src/main/AndroidManifest.xml")
t = m.read_text()
if "USE_BIOMETRIC" not in t:
    t = t.replace("<application", '<uses-permission android:name="android.permission.USE_BIOMETRIC"/>\n    <application', 1)
t = re.sub(r'android:label="[^"]*"', 'android:label="GEB Móvil"', t, count=1)
t = t.replace("<application", '<application\n        android:allowBackup="false"\n        android:usesCleartextTraffic="false"', 1)
m.write_text(t)
PY

grep -n "FlutterFragmentActivity" -r android/app/src/main
grep -n -E "minSdk|signingConfig|GEB_KEYSTORE" android/app/build.gradle.kts
grep -n -E "USE_BIOMETRIC|allowBackup|usesCleartextTraffic|android:label" android/app/src/main/AndroidManifest.xml
