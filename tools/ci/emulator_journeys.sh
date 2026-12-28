#!/usr/bin/env bash
# Démarre un émulateur Android et y joue les parcours de integration_test/.
set -euo pipefail
image='system-images;android-34;google_apis;x86_64'
tools="$ANDROID_HOME/cmdline-tools/latest/bin"
adb="$ANDROID_HOME/platform-tools/adb"
export ANDROID_AVD_HOME="$RUNNER_TEMP/avd"
mkdir -p "$ANDROID_AVD_HOME"

# Les machines de GitHub sont jetables et presque pleines : place à l'image
# Android. Jamais ailleurs.
if [ "${GITHUB_ACTIONS:-}" = true ]; then
  sudo rm -rf /usr/share/dotnet /opt/ghc /usr/local/.ghcup /usr/share/swift \
    /opt/hostedtoolcache/CodeQL
  df -h / | tail -1
fi

# L'accélération matérielle des machines de GitHub.
echo 'KERNEL=="kvm", GROUP="kvm", MODE="0666", OPTIONS+="static_node=kvm"' |
  sudo tee /etc/udev/rules.d/99-kvm.rules > /dev/null
sudo udevadm control --reload-rules
sudo udevadm trigger --name-match=kvm

(yes || true) | "$tools/sdkmanager" --install emulator platform-tools "$image" > /dev/null
echo no | "$tools/avdmanager" create avd --name parcours --package "$image" --device pixel_6
"$ANDROID_HOME/emulator/emulator" -avd parcours -no-window -no-audio -no-boot-anim \
  -no-snapshot -gpu swiftshader_indirect > "$RUNNER_TEMP/emulator.log" 2>&1 &

if ! timeout 300 "$adb" wait-for-device shell \
  'while [ "$(getprop sys.boot_completed)" != 1 ]; do sleep 2; done'; then
  cat "$RUNNER_TEMP/emulator.log"
  exit 1
fi
for setting in window_animation_scale transition_animation_scale animator_duration_scale; do
  "$adb" shell settings put global "$setting" 0
done
"$adb" shell input keyevent 82

flutter test integration_test -d emulator-5554
