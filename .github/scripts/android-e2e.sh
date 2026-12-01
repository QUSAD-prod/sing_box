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
./run_e2e_server.sh &
SERVER_PID=$!
./grant_vpn_consent.sh &
CONSENT_PID=$!
trap 'kill $SERVER_PID $CONSENT_PID 2>/dev/null || true' EXIT

cd "$GITHUB_WORKSPACE/example"
flutter test integration_test/vpn_e2e_test.dart -d emulator-5554 --dart-define=E2E_HOST=10.0.2.2
flutter test integration_test/permission_e2e_test.dart -d emulator-5554
SING_BOX_CORE=lx flutter test integration_test/lx_e2e_test.dart -d emulator-5554 --dart-define=E2E_HOST=10.0.2.2
