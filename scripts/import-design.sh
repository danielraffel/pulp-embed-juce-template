#!/usr/bin/env bash
# Import a Figma plugin export through the Vellum importer and write the
# resulting DesignIR JSON.
#
# usage: scripts/import-design.sh [output-dir] [scene.pulp.json]
#
# VELLUM_SDK_ROOT is the unpacked Vellum release archive: the directory that
# holds vellum_cli.py, metadata.json, design-ir/ and node/. Without a source
# argument the script imports pulp-view-embed's sample, found through
# PULP_VIEW_EMBED_DIR.
set -euo pipefail

output_dir="${1:-build/imported-design}"
source_file="${2:-${PULP_VIEW_EMBED_DIR:-}/fixtures/figma-vst-style/scene.pulp.json}"
root="${VELLUM_SDK_ROOT:-}"

[[ -n "$root" && -f "$root/vellum_cli.py" ]] || { echo "Set VELLUM_SDK_ROOT to the unpacked Vellum SDK archive (needs vellum_cli.py)" >&2; exit 1; }
[[ -s "$source_file" ]] || { echo "Missing or empty design: $source_file" >&2; exit 1; }

export VELLUM_BACKEND="$root/design-ir/bin/vellum-backend.js"
export PATH="$root/node/bin:$PATH"

work="$(mktemp -d "${TMPDIR:-/tmp}/vellum-import.XXXXXX")"
trap 'rm -rf "$work"' EXIT
vellum() { python3 "$root/vellum_cli.py" --json "$@"; }

vellum doctor || true
vellum create imported-ui --directory "$work/project" --no-verify
vellum import --project "$work/project" --source-type figma-plugin "$source_file" --as main

ir="$work/project/design/ir/sources/main.designir.json"
[[ -s "$ir" ]] || { echo "Vellum wrote no DesignIR at design/ir/sources/main.designir.json" >&2; exit 1; }
mkdir -p "$output_dir"
cp "$ir" "$output_dir/imported-ui.ir.json"
echo "VELLUM_IMPORT_OK $output_dir/imported-ui.ir.json"
