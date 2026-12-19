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
prev = bytearray(stride)
ink = 0
for row in range(height):
    start = row * (stride + 1)
    ftype = raw[start]
    line = bytearray(raw[start + 1:start + 1 + stride])
    for i in range(stride):
        a = line[i - 4] if i >= 4 else 0
        b = prev[i]
        c = prev[i - 4] if i >= 4 else 0
        if ftype == 0: pred = 0
        elif ftype == 1: pred = a
        elif ftype == 2: pred = b
        elif ftype == 3: pred = (a + b) // 2
        elif ftype == 4:
            p = a + b - c
            pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
            pred = a if pa <= pb and pa <= pc else (b if pb <= pc else c)
        else: raise SystemExit(f"self-check PNG has an unknown filter {ftype}")
        line[i] = (line[i] + pred) & 255
    prev = line
    ink += sum(1 for i in range(0, stride, 4) if line[i:i+4] != b"\x00\x00\x00\x00")
if ink < 256: raise SystemExit(f"self-check PNG is blank ({ink} non-transparent pixels)")
print(f"HEADLESS_RENDER_OK {width}x{height} nonTransparentPixels={ink}")
PY
chmod +x scripts/import-design.sh scripts/headless-selfcheck.sh
git add fixtures/gain-knob/design.html scripts && git status --short