#!/usr/bin/env bash
# Builds herdr-mobile for the Supernote Manta: upstream at $TAG plus
# patches/eink.patch, signed with signing/manta.jks, into dist/.
#   ./build.sh            build
#   ./build.sh install    build, then adb install -r to the connected Supernote
set -euo pipefail
cd "$(dirname "$0")"
TAG="${TAG:-v0.1.82}"   # keep at an upstream release: hosts download herdr-host for this version
export ANDROID_HOME="${ANDROID_HOME:-$HOME/Android/Sdk}"
export JAVA_HOME="${JAVA_HOME:-$HOME/.cache/jdk-17}"
export PATH="$HOME/.cache/flutter-3.47.6/bin:$ANDROID_HOME/platform-tools:$PATH"

[ -d upstream ] || git clone https://github.com/tuan3w/herdr-mobile.git upstream
git -C upstream fetch --tags -q
git -C upstream checkout -q -f "$TAG"
git -C upstream clean -fdq app/lib app/android
git -C upstream apply --whitespace=nowarn ../patches/eink.patch
cp signing/key.properties upstream/app/android/key.properties

cd upstream/app
flutter pub get
# Both ARM ABIs, like upstream: the Manta userspace may be 32- or 64-bit.
flutter build apk --release --target-platform android-arm,android-arm64
cd ../..
mkdir -p dist
out="dist/herdr-manta-${TAG#v}.apk"
cp upstream/app/build/app/outputs/flutter-apk/app-release.apk "$out"
sha256sum "$out"

if [ "${1:-}" = install ]; then
  adb devices
  adb install -r "$out"
fi
