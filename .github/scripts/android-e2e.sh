#!/usr/bin/env bash
# android-emulator-runner executes its `script` input line by line in separate
# shells, so cd/export/background jobs only survive inside a single script file.
set -euo pipefail

curl -fsSL -o /tmp/xray.zip https://github.com/XTLS/Xray-core/releases/download/v26.9.9/Xray-linux-64.zip
unzip -q -o /tmp/xray.zip -d /tmp/xray xray geoip.dat geosite.dat
chmod +x /tmp/xray/xray
export XRAY_BIN=/tmp/xray/xray
export ADB="$ANDROID_HOME/platform-tools/adb"

cd "$GITHUB_WORKSPACE/example/integration_test/server"
# setsid gives each daemon its own process group so the EXIT trap can kill the
# whole tree; output goes to files so surviving children cannot hold the
# action's stdout pipes open (that hangs the step until the job timeout).
setsid ./run_e2e_server.sh >/tmp/e2e_server.log 2>&1 &
SERVER_PID=$!
setsid ./grant_vpn_consent.sh >/dev/null 2>&1 &
CONSENT_PID=$!
setsid "$ADB" logcat -v time >/tmp/e2e_logcat.log 2>&1 &
LOGCAT_PID=$!
trap 'status=$?; kill -- -$SERVER_PID -$CONSENT_PID -$LOGCAT_PID 2>/dev/null || true
  if [ "$status" -ne 0 ]; then
    echo "--- sing-box server log (tail) ---"; tail -n 200 /tmp/e2e_server.log
    echo "--- app logcat (tail) ---"
    grep -a -E "/(sing_box|GoLog|flutter|AndroidRuntime)\(" /tmp/e2e_logcat.log | tail -n 300
  fi' EXIT

cd "$GITHUB_WORKSPACE/example"
flutter test integration_test/vpn_e2e_test.dart -d emulator-5554 --dart-define=E2E_HOST=10.0.2.2

# The permission suite asserts that consent is absent: stop the grant loop
# and revoke it, then bring the loop back for the lx suite. flutter test
# uninstalls the app after a suite, so the package may already be gone here
# ("No UID") — a fresh install has no consent either way.
kill -- -$CONSENT_PID 2>/dev/null || true
"$ADB" shell appops set com.qusadprod.sing_box_example ACTIVATE_VPN ignore || true
flutter test integration_test/permission_e2e_test.dart -d emulator-5554
cd "$GITHUB_WORKSPACE/example/integration_test/server"
setsid ./grant_vpn_consent.sh >/dev/null 2>&1 &
CONSENT_PID=$!
cd "$GITHUB_WORKSPACE/example"
SING_BOX_CORE=lx flutter test integration_test/lx_e2e_test.dart -d emulator-5554 --dart-define=E2E_HOST=10.0.2.2
