#!/usr/bin/env bash
set -euo pipefail
app="${1:?usage: headless-selfcheck.sh /path/to/Standalone [output-dir]}"
output_dir="${2:-build/selfcheck}"
mkdir -p "$output_dir"
log="$output_dir/selfcheck.log"
PULP_EMBED_SELFCHECK=1 PULP_EMBED_OUT="$output_dir" "$app" >"$log" 2>&1
grep -q 'SELFCHECK opened=1' "$log"
grep -q 'liveCapture=ok' "$log"
grep -q 'deterministic=ok' "$log"
grep -q 'boundParams=1' "$log"
grep -q 'size=360x240' "$log"
python3 - "$output_dir/template-render.png" <<'PY'
import pathlib, struct, sys, zlib
path = pathlib.Path(sys.argv[1])
data = path.read_bytes()
if data[:8] != b"\x89PNG\r\n\x1a\n": raise SystemExit("self-check did not write a PNG")
pos = 8
width = height = None
payload = bytearray()
while pos < len(data):
    size = struct.unpack(">I", data[pos:pos+4])[0]
    kind = data[pos+4:pos+8]
    chunk = data[pos+8:pos+8+size]
    pos += 12 + size
    if kind == b"IHDR":
        width, height, depth, color, *_ = struct.unpack(">IIBBBBB", chunk)
        if (depth, color) != (8, 6): raise SystemExit("self-check PNG is not RGBA8")
    elif kind == b"IDAT": payload.extend(chunk)
    elif kind == b"IEND": break
if not width or not height: raise SystemExit("self-check PNG has no dimensions")
raw = zlib.decompress(payload)
stride = width * 4
ink = 0
for row in range(height):
    if raw[row * (stride + 1)] != 0: raise SystemExit("self-check PNG uses an unsupported filter")
    pixels = raw[row * (stride + 1) + 1:(row + 1) * (stride + 1)]
    ink += sum(1 for i in range(0, len(pixels), 4) if pixels[i:i+4] != b"\x00\x00\x00\x00")
if ink < 256: raise SystemExit(f"self-check PNG is blank ({ink} non-transparent pixels)")
print(f"HEADLESS_RENDER_OK {width}x{height} nonTransparentPixels={ink}")
PY
chmod +x scripts/import-design.sh scripts/headless-selfcheck.sh
git add fixtures/gain-knob/design.html scripts && git status --short