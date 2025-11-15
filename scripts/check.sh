#!/usr/bin/env bash
set -euo pipefail

swift test --parallel
TMP_SCHEMA=$(mktemp)
trap 'rm -f "$TMP_SCHEMA"' EXIT
swift run AxisTool schema --output "$TMP_SCHEMA" >/dev/null
diff -q Schemas/InputMap.schema.json "$TMP_SCHEMA" || {
  echo "Schema is out of date. Run 'swift run AxisTool schema --output Schemas/InputMap.schema.json'" >&2
  exit 1
}
