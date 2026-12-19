#!/usr/bin/env bash
set -euo pipefail
repo_dir="$(cd "$(dirname "$0")/.." && pwd)"
importer="${PULP_IMPORT_DESIGN:-}"
if [[ -z "$importer" && -n "${PULP_SDK_DIR:-}" ]]; then importer="$PULP_SDK_DIR/bin/pulp-import-design"; fi
if [[ -z "$importer" || ! -x "$importer" ]]; then
  echo "pulp-import-design is required. Set PULP_IMPORT_DESIGN or PULP_SDK_DIR." >&2
  exit 2
fi
output_dir="${1:-build/imported-design}"
mkdir -p "$output_dir"
"$importer" --from html --file "$repo_dir/fixtures/gain-knob/design.html" --offline --emit ir-json --output "$output_dir/gain-knob.ir.json"
python3 - "$output_dir/gain-knob.ir.json" <<'PY'
import json
import pathlib
import sys
path = pathlib.Path(sys.argv[1])
data = json.loads(path.read_text())
if data.get("version") != 1 or data.get("source") != "html":
    raise SystemExit("Vellum import did not produce DesignIR v1 from the sample design")
print(f"VELLUM_IMPORT_OK {path}")
PY
