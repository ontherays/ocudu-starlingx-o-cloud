#!/bin/bash
# SPDX-License-Identifier: Apache-2.0
# Lint and render the three charts with the example values.
# Run from any folder: tests/check-charts.sh
# Expected output: one "ok" line per chart, then "All charts passed."

set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
EXAMPLE="$ROOT/example-values"
OUT="$(mktemp -d)"
trap 'rm -rf -- "$OUT"' EXIT
failed=0

for role in gnb cu du; do
    chart="$ROOT/charts/ocudu-$role"
    values="$EXAMPLE/$role-values.yaml"
    if ! helm lint "$chart" -f "$values" > "$OUT/lint-$role.txt" 2>&1; then
        echo "FAIL ocudu-$role: helm lint"; grep -E 'ERROR|error' "$OUT/lint-$role.txt"; failed=1; continue
    fi
    if ! helm template "ocudu-$role" "$chart" -n ocudu -f "$values" > "$OUT/$role.yaml" 2> "$OUT/$role.err"; then
        echo "FAIL ocudu-$role: helm template"; head -3 "$OUT/$role.err"; failed=1; continue
    fi
    # The example values must replace every <PLACEHOLDER> of the chart values.
    left=$(grep -ohE '<[A-Z][A-Z0-9_]*>' "$chart/values.yaml" | sort -u | grep -oFf - "$OUT/$role.yaml" | sort -u | tr '\n' ' ')
    if [ -n "$left" ]; then
        echo "FAIL ocudu-$role: placeholders left in the render: $left"; failed=1; continue
    fi
    echo "ok ocudu-$role: lint passed, $(grep -c '^kind:' "$OUT/$role.yaml") objects rendered"
done

if [ "$failed" -ne 0 ]; then
    echo "At least one chart failed."
    exit 1
fi
echo "All charts passed."
