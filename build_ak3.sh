#!/usr/bin/env bash
# build_ak3.sh — Pack kernel image into an AnyKernel3 zip + auto-generate metadata.
# Usage: ./build_ak3.sh <path/to/Image.gz-dtb>
# Windows: jalankan lewat Git Bash. Butuh python3 (untuk zip) dan file Image.gz-dtb hasil build.
set -eu

IMG="${1:-}"
[ -f "$IMG" ] || { echo "Usage: $0 <Image.gz-dtb>"; exit 1; }

KERNEL_NAME="${KERNEL_NAME:-YourKernel}"
KERNEL_VER="${KERNEL_VER:-X1.0}"
DEVICE="lavender"
OUT_ZIP="${KERNEL_NAME}-${KERNEL_VER}-${DEVICE}.zip"

# --- Ekstrak versi Linux nyata dari binary (sumber kebenaran tunggal) ---
LINUX_VER=$(python - "$IMG" <<'PYEOF'
import sys, zlib, re
data = open(sys.argv[1], 'rb').read()
try:
    dec = zlib.decompressobj(16 + zlib.MAX_WBITS)
    raw = dec.decompress(data)
except Exception:
    raw = data
m = re.search(rb'Linux version ([0-9][^\n(]*?)\s*\(', raw)
print(m.group(1).decode().strip() if m else "unknown")
PYEOF
)
echo ">> Detected kernel: $LINUX_VER"

# --- Banner (ditampilkan saat flash) ---
cat > banner <<EOF
────────────────────────────────────────────
  • Kernel   : $KERNEL_NAME
  • Version  : $KERNEL_VER
  • Device   : Redmi Note 7 (lavender)
  • Linux    : $LINUX_VER
  • Builder  : ${BUILDER:-You}
────────────────────────────────────────────
EOF

# --- .metadata (auto-generate, tidak pernah basi lagi) ---
BUILD_DATE=$(date '+%Y-%m-%d %H:%M:%S')
cat > .metadata <<EOF
[KERNEL_INFO]
NAME=$KERNEL_NAME
VERSION_FULL=$LINUX_VER-$KERNEL_VER-$DEVICE
LINUX=$LINUX_VER
DEVICE=$DEVICE
BUILD_DATE=$BUILD_DATE
SOURCE_IMAGE=$IMG
EOF

# --- Zip: deflate, tanpa folder parent, banner & metadata ikut ---
python - "$OUT_ZIP" "$IMG" <<'PYEOF'
import sys, zipfile, os
zip_name, img = sys.argv[1], sys.argv[2]
INCLUDE = ['META-INF/', 'tools/', 'LICENSE', 'anykernel.sh', 'banner', '.metadata']
if os.path.exists(zip_name):
    os.remove(zip_name)
z = zipfile.ZipFile(zip_name, 'w', zipfile.ZIP_DEFLATED)
for item in INCLUDE:
    if os.path.isdir(item):
        for root, _, files in os.walk(item):
            for f in files:
                p = os.path.join(root, f)
                z.write(p, p)
    elif os.path.exists(item):
        z.write(item, item)
    else:
        print(f"  !! missing: {item}")
# Image.gz-dtb harus STORED agar crc cepat dicek magiskboot
z.write(img, 'Image.gz-dtb', zipfile.ZIP_STORED)
z.close()
print(f"  written: {zip_name}")
PYEOF

echo ">> Done: $OUT_ZIP  (kernel $LINUX_VER)"
echo ">> Cek flash: sisi recovery => 'Installing... Done' tanpa error."
