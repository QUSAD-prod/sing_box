#!/usr/bin/env bash
# Local servers for example/integration_test/vpn_e2e_test.dart (Android emulator).
# Everything listens on 127.0.0.1 only; the emulator reaches it as 10.0.2.2.
#
#   SING_BOX_BIN=/path/to/sing-box example/integration_test/server/run_e2e_server.sh
#
# * sing-box: shadowsocks :8388, vless :10086, 203.0.113.80 -> 127.0.0.1 rewrite
# * HTTP :18080 serving probe.txt and the test rule-sets (compiled to .srs)
#
# For lx_e2e_test.dart (an example app built with the sing-box-lx core) also:
# * XRAY_BIN=/path/to/xray (Xray-core): VLESS + XHTTP :10087, + REALITY
#   :10088, VLESS encryption (ML-KEM-768) :10089 (xray.json)
# * SING_BOX_LX_BIN=/path/to/sing-box-lx: AmneziaWG 3 :51830/udp and
#   AmneziaWG 2 :51831/udp endpoints (awg_server.json)
set -euo pipefail
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BIN="${SING_BOX_BIN:?set SING_BOX_BIN to a sing-box 1.14 binary}"
for rules in "$DIR"/rules/*.json; do
  "$BIN" rule-set compile -o "$DIR/www/$(basename "${rules%.json}").srs" "$rules"
done
python3 -m http.server 18080 --bind 127.0.0.1 --directory "$DIR/www" &
PIDS=($!)
trap 'kill "${PIDS[@]}" 2>/dev/null' EXIT
if [[ -n "${XRAY_BIN:-}" ]]; then
  "$XRAY_BIN" run -c "$DIR/xray.json" &
  PIDS+=($!)
fi
if [[ -n "${SING_BOX_LX_BIN:-}" ]]; then
  "$SING_BOX_LX_BIN" run -c "$DIR/awg_server.json" &
  PIDS+=($!)
fi
"$BIN" run -c "$DIR/server.json"
