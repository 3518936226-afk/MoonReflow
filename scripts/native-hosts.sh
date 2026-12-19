#!/bin/sh
# Run after verify.py --full --moonetui ... has prepared both local workspaces.
set -eu
base=$(cd "${1:?pass the output directory of verify.py}" && pwd)
cd "$base/openseek/openseek_tui"
echo 'OpenSeek Native'
# Keep diagnostics visible. The upstream Unicode dependencies have deprecations.
moon test tui/doc tui/internal/text tui/internal/surface tui/reflow --target native --frozen
cd "$base/moonetui/adapter"
echo 'MoonetUI Native'
moon test checks inspect --target native --frozen --dry-run > ../native-plan.txt
moon run demo --release --target native --frozen --dry-run >> ../native-plan.txt
(cd ../moonetui && moon test src/examples/logs --target native --frozen --dry-run) >> ../native-plan.txt
if grep -E 'moonx|pre-build' ../native-plan.txt; then
  echo 'Unexpected generator in native plan' >&2
  exit 19
fi
(cd ../moonetui && moon test src/examples/logs --target native --frozen -d)
moon test checks inspect --target native --frozen -d
moon run demo --release --target native --frozen -d > ../native.ndjson
sha256sum ../native.ndjson ../js.ndjson
diff -u ../js.ndjson ../native.ndjson
echo 'PASS Native trace equals JS output'
