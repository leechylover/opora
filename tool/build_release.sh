#!/usr/bin/env bash
# Сборка релизных APK Opora для распространения без Google Play.
#
# Требуется: Flutter 3.35.4, Android SDK 36, JDK 21,
# заполненный android/key.properties и ключ android/release-key.jks.
#
# На выходе — universal APK и APK под arm64 / armeabi-v7a с одинаковым
# versionCode, чтобы их можно было ставить друг поверх друга.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

VERSION="$(awk '/^version:/ {print $2}' pubspec.yaml | cut -d+ -f1)"
OUT="dist/opora-$VERSION"
PROPS="$ROOT/android/key.properties"

if [[ ! -f "$PROPS" ]]; then
  echo "Нет $PROPS — релизная подпись не настроена." >&2
  exit 1
fi

get_prop() { grep -E "^$1=" "$PROPS" | head -1 | cut -d= -f2-; }
STORE_PASS="$(get_prop storePassword)"
KEY_PASS="$(get_prop keyPassword)"
ALIAS="$(get_prop keyAlias)"
STORE_REL="$(get_prop storeFile)"
STORE_FILE="$(cd "$ROOT/android/app" && realpath "$STORE_REL")"

if [[ ! -f "$STORE_FILE" ]]; then
  echo "Не найден ключ: $STORE_FILE" >&2
  exit 1
fi

SDK="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-$HOME/Android/Sdk}}"
BT="$(find "$SDK/build-tools" -maxdepth 1 -mindepth 1 -type d | sort -V | tail -1)"
APKSIGNER="$BT/apksigner"

mkdir -p "$OUT"
flutter pub get

echo "==> Universal APK"
flutter build apk --release
cp build/app/outputs/flutter-apk/app-release.apk "$OUT/opora-$VERSION-universal.apk"

# Собираем один ABI, выкидываем чужие lib/* и подписываем заново.
build_abi() {
  local platform="$1" abi="$2" drop1="$3" drop2="$4" name="$5"
  echo "==> $abi"
  flutter build apk --release --target-platform "$platform"
  local apk="$OUT/$name"
  cp build/app/outputs/flutter-apk/app-release.apk "$apk"
  zip -q -d "$apk" "lib/$drop1/*" "lib/$drop2/*"
  "$APKSIGNER" sign \
    --ks "$STORE_FILE" --ks-key-alias "$ALIAS" \
    --ks-pass "pass:$STORE_PASS" --key-pass "pass:$KEY_PASS" \
    --v4-signing-enabled false \
    --out "$apk.signed" "$apk"
  mv "$apk.signed" "$apk"
}

build_abi android-arm64 arm64-v8a armeabi-v7a x86_64 "opora-$VERSION-arm64-v8a.apk"
build_abi android-arm armeabi-v7a arm64-v8a x86_64 "opora-$VERSION-armeabi-v7a.apk"

(
  cd "$OUT"
  sha256sum ./*.apk > SHA256SUMS.txt
)

echo
echo "Готово: $OUT"
ls -lh "$OUT"
