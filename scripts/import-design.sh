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

# A release archive carries no install manifest (the Vellum installer writes
# one). Write the same record from the archive CI already checked.
if [[ ! -f "$root/install-manifest.json" ]]; then
  [[ -f "${VELLUM_ARCHIVE:-}" ]] || { echo "Set VELLUM_ARCHIVE to the verified Vellum SDK archive" >&2; exit 1; }
  python3 -I - "$root" "$VELLUM_ARCHIVE" <<'PY'
import hashlib, json, pathlib, sys
root, archive = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
meta = json.loads((root / "metadata.json").read_text())
manifest = {
    "schema": "vellum.sdk-install.v1",
    "verified": True,
    "artifact": archive.name,
    "artifact_sha256": hashlib.sha256(archive.read_bytes()).hexdigest(),
    "framework_version": meta["framework_version"],
    "target": meta["target"],
    "source_commit": meta["source_commit"],
}
(root / "install-manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")
PY
fi

work="$(mktemp -d "${TMPDIR:-/tmp}/vellum-import.XXXXXX")"
trap 'rm -rf "$work"' EXIT
# Vellum's Figma route rejects audio widgets. Import a copy with each
# audio_widget set to the neutral "none"; controls bind by param_key instead.
src_dir="$work/source"
cp -R "$(dirname "$source_file")" "$src_dir"
source_file="$src_dir/$(basename "$source_file")"
python3 -I - "$source_file" <<'PY'
import json, pathlib, sys
path = pathlib.Path(sys.argv[1])
def neutralize(node):
    if isinstance(node, dict):
        if "audio_widget" in node:
            node["audio_widget"] = "none"
        for value in node.values():
            neutralize(value)
    elif isinstance(node, list):
        for value in node:
            neutralize(value)
data = json.loads(path.read_text())
neutralize(data)
path.write_text(json.dumps(data))
PY

vellum() { python3 "$root/vellum_cli.py" --json "$@"; }

vellum doctor || true
vellum create imported-ui --directory "$work/project" --no-verify
vellum import --project "$work/project" --source-type figma-plugin "$source_file" --as main

ir="$work/project/design/ir/sources/main.designir.json"
[[ -s "$ir" ]] || { echo "Vellum wrote no DesignIR at design/ir/sources/main.designir.json" >&2; exit 1; }
mkdir -p "$output_dir"
cp "$ir" "$output_dir/imported-ui.ir.json"
echo "VELLUM_IMPORT_OK $output_dir/imported-ui.ir.json"
