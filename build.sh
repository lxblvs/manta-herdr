#!/usr/bin/env bash
# Builds herdr-mobile for the Supernote Manta: upstream at $TAG plus
# patches/eink.patch, signed with signing/manta.jks, into dist/.
#   ./build.sh            build
#   ./build.sh install    build, then adb install -r to the connected Supernote
set -euo pipefail
cd "$(dirname "$0")"
TAG="${TAG:-v0.1.82}"   # an upstream release; the app carries its own herdr-host (below)
# Toolchain locations; each can be overridden from the environment.
export ANDROID_HOME="${ANDROID_HOME:-$HOME/Android/Sdk}"
export JAVA_HOME="${JAVA_HOME:-$HOME/.cache/jdk-17}"
FLUTTER_BIN="${FLUTTER_BIN:-$HOME/.cache/flutter-3.47.6/bin}"   # upstream pins Flutter 3.47
export PATH="$FLUTTER_BIN:$ANDROID_HOME/platform-tools:$HOME/.cargo/bin:$PATH"

# Your own release key. Keep it: an APK signed with another key cannot
# update one already installed.
if [ ! -f signing/key.properties ]; then
  cat >&2 <<'MSG'
No signing key. Make one once (and back it up):
  mkdir -p signing
  keytool -genkeypair -v -keystore signing/manta.jks -alias manta \
    -keyalg RSA -keysize 4096 -validity 10000
then write signing/key.properties:
  storeFile=<absolute path to>/signing/manta.jks
  storePassword=...
  keyAlias=manta
  keyPassword=...
MSG
  exit 1
fi

[ -d upstream ] || git clone https://github.com/tuan3w/herdr-mobile.git upstream
git -C upstream fetch --tags -q
git -C upstream checkout -q -f "$TAG"
git -C upstream clean -fdq app/lib app/android app/test
git -C upstream apply --whitespace=nowarn ../patches/eink.patch
cp signing/key.properties upstream/app/android/key.properties

# Our herdr-host (it adds fs.write, for editing files), static for Linux x86_64.
# The app carries it and installs it on a machine over SSH; no download.
# Needs Rust with the musl target: rustup target add x86_64-unknown-linux-musl
(cd upstream/rust && cargo build --release --locked -q -p host --target x86_64-unknown-linux-musl)
mkdir -p upstream/app/assets/host
cp upstream/rust/target/x86_64-unknown-linux-musl/release/herdr-host upstream/app/assets/host/herdr-host-linux-x86_64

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
