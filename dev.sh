#!/usr/bin/env bash
# Runs the patched app on a Manta-like emulator, with hot reload, to polish
# before sideloading. The AVD "manta": Android 11 (the Manta's base), no Google
# services, 1920x2560 portrait, density 320, hardware keyboard.
#
#   ./dev.sh          boot the emulator (if not up), greyscale it, flutter run
#   ./dev.sh shot     screenshot the emulator into dist/shots/
#
# In flutter run: r = hot reload, R = hot restart, q = quit. Edit the code in
# upstream/app; when happy, save the patch:
#   git -C upstream add -N app && git -C upstream diff > patches/eink.patch
#
# What this does NOT show: e-ink refresh, ghosting and the panel's slowness.
# Greyscale and no-animation can be judged here; flicker only on the device.
set -euo pipefail
cd "$(dirname "$0")"
export ANDROID_HOME="${ANDROID_HOME:-$HOME/Android/Sdk}"
export JAVA_HOME="${JAVA_HOME:-$HOME/.cache/jdk-17}"
FLUTTER_BIN="${FLUTTER_BIN:-$HOME/.cache/flutter-3.47.6/bin}"
export PATH="$FLUTTER_BIN:$ANDROID_HOME/platform-tools:$ANDROID_HOME/emulator:$PATH"

serial() { adb devices | awk '/^emulator-/{print $1; exit}'; }

if [ "${1:-}" = shot ]; then
  mkdir -p dist/shots
  f="dist/shots/$(date +%H%M%S).png"
  adb -s "$(serial)" exec-out screencap -p > "$f"
  echo "$f"
  exit 0
fi

if [ -z "$(serial)" ]; then
  # -no-snapshot-save keeps each boot clean; drop it to keep app state.
  # Software GL by default: with -gpu host (NVIDIA, COSMIC on Wayland),
  # minimising the emulator window took the whole desktop session down.
  # GPU=host ./dev.sh to try the host GPU again.
  nohup emulator -avd manta -no-snapshot-save -no-boot-anim -gpu "${GPU:-swiftshader_indirect}" >/tmp/manta-emulator.log 2>&1 &
  echo "emulator pid $!; log /tmp/manta-emulator.log"
  until [ -n "$(serial)" ]; do sleep 1; done
fi
s="$(serial)"
adb -s "$s" wait-for-device
until [ "$(adb -s "$s" shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = 1 ]; do sleep 2; done

# Greyscale the whole display (Developer options > Simulate colour space >
# Monochromacy), the nearest thing to the Manta's 16-grey panel.
adb -s "$s" shell settings put secure accessibility_display_daltonizer_enabled 1
adb -s "$s" shell settings put secure accessibility_display_daltonizer 0

cd upstream/app
exec flutter run -d "$s"
