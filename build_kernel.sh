#!/usr/bin/env bash
# build_kernel.sh — Build kernel lavender 4.4 varian KSU (WSL2 Ubuntu / Linux native).
# Output: Image.gz-dtb yang langsung dicopy ke Template AnyKernel3-Lavender.
#
# Usage (di dalam WSL/Linux):
#   ./build_kernel.sh                      # default: KernelSU-Next legacy
#   KSU_VARIANT=backslash ./build_kernel.sh
#   KERNEL_BRANCH=nama_branch ./build_kernel.sh
#
set -euo pipefail

### ============================ KONFIGURASI ============================ ###
KERNEL_REPO="https://github.com/Sa-Sajjad/kernel_xiaomi_lavender.git"   # base Nyxion 4.4
KERNEL_BRANCH="${KERNEL_BRANCH:-}"                    # kosong = auto-detect
KSU_VARIANT="${KSU_VARIANT:-ksunext}"                 # ksunext|backslash|sukisu|resukisu|clean
DEFCONFIG="${DEFCONFIG:-lavender_defconfig}"
TOOLCHAIN_REPO="https://github.com/kdrag0n/proton-clang.git"          # Proton Clang 13 (teruji di KukuBima)
AK3_TEMPLATE="${AK3_TEMPLATE:-/mnt/c/Users/LANDAIPROJECT/Documents/MODUL MOD/Modul/Template/AnyKernel3-Lavender}"
WORK="$HOME/kernel-build/lavender"
THREADS="$(nproc)"

### ============================ 0. DEPENDENCI ============================ ###
need() { command -v "$1" >/dev/null 2>&1; }
MISSING=""
for p in git curl make bc bison flex perl python3 libssl-dev zip; do need "${p%%-dev}" || MISSING="$MISSING $p"; done
if [ -n "$MISSING" ]; then
  echo ">> Install dependensi: sudo apt-get update && sudo apt-get install -y build-essential$MISSING ccache"
  exit 1
fi

### ============================ 1. TOOLCHAIN ============================ ###
mkdir -p "$WORK"; cd "$WORK"
if [ ! -d proton-clang ]; then
  echo ">> Clone toolchain (shallow, ~2 menit)..."
  git clone --depth=1 "$TOOLCHAIN_REPO" proton-clang
fi
export PATH="$WORK/proton-clang/bin:$PATH"
need clang || { echo "!! clang tidak ditemukan di toolchain"; exit 1; }
clang --version | head -1

### ============================ 2. KERNEL SOURCE ============================ ###
if [ ! -d kernel/.git ]; then
  echo ">> Clone kernel source (shallow)..."
  git clone --depth=1 "$KERNEL_REPO" kernel || { rm -rf kernel; git clone "$KERNEL_REPO" kernel; }
fi
cd kernel

# --- Branch auto-detect (kandidat umum lavender 4.4 utk A10/A11) ---
if [ -z "$KERNEL_BRANCH" ]; then
  BRANCHES=$(git ls-remote --heads origin | awk '{print $2}' | sed 's|refs/heads/||')
  for cand in 11 eleven 10 ten a11 a10 lineage-18.1 lineage-17.1 18 17; do
    if echo "$BRANCHES" | grep -qx "$cand"; then KERNEL_BRANCH="$cand"; break; fi
  done
  if [ -z "$KERNEL_BRANCH" ]; then
    echo "!! Branch tidak terdeteksi otomatis. Branch tersedia:"
    echo "$BRANCHES"
    echo ">> Jalankan ulang: KERNEL_BRANCH=<nama> ./build_kernel.sh"
    exit 1
  fi
fi
echo ">> Branch: $KERNEL_BRANCH"
git fetch --depth=1 origin "$KERNEL_BRANCH" 2>/dev/null && git checkout -f "$KERNEL_BRANCH" || \
  { echo "!! Branch '$KERNEL_BRANCH' tidak ada. Branch tersedia:"; git ls-remote --heads origin | awk '{print $2}'; exit 1; }

### ============================ 3. INTEGRASI KSU ============================ ###
case "$KSU_VARIANT" in
  ksunext)   KSU_URL="https://raw.githubusercontent.com/KernelSU-Next/KernelSU-Next/legacy/kernel/setup.sh" ;;
  backslash) KSU_URL="https://raw.githubusercontent.com/backslashxx/KernelSU/next/kernel/setup.sh" ;;
  sukisu)    KSU_URL="https://raw.githubusercontent.com/xiziya/SukiSU_Non-GKI/builtin/kernel/setup.sh" ;;
  resukisu)  KSU_URL="https://raw.githubusercontent.com/rsuntk/ReSukiSU/main/kernel/setup.sh" ;;
  clean)     KSU_URL="" ;;
  *) echo "!! KSU_VARIANT tidak dikenal: $KSU_VARIANT"; exit 1 ;;
esac
if [ -n "$KSU_URL" ]; then
  echo ">> Integrasi KSU driver: $KSU_VARIANT"
  curl -LSs "$KSU_URL" | sh -s -- || { echo "!! setup.sh gagal"; exit 1; }
fi
grep -q 'source "drivers/kernelsu/Kconfig"' drivers/Kconfig 2>/dev/null || \
  echo 'source "drivers/kernelsu/Kconfig"' >> drivers/Kconfig
grep -q 'kernelsu' drivers/Makefile 2>/dev/null || \
  echo 'obj-$(CONFIG_KSU) += kernelsu/' >> drivers/Makefile

### ============================ 4. DEFCONFIG ============================ ###
echo ">> Build deps: make O=out ARCH=arm64 ${DEFCONFIG}"
make O=out ARCH=arm64 "$DEFCONFIG"
CFG="out/.config"
./scripts/config --file "$CFG" \
  -e KALLSYMS -e KALLSYMS_ALL \
  -e KSU ${KSU_VARIANT:+$( [ "$KSU_VARIANT" = clean ] && echo -d KSU || true )}
grep -q "KSU_MANUAL_HOOK" drivers/kernelsu/Kconfig 2>/dev/null && ./scripts/config --file "$CFG" -e KSU_MANUAL_HOOK || true
make O=out ARCH=arm64 olddefconfig

### ============================ 5. BUILD ============================ ###
echo ">> Build dimulai (-j$THREADS). Durasi tipikal 20-60 menit."
make O=out ARCH=arm64 \
  CC=clang CROSS_COMPILE=aarch64-linux-gnu- \
  CROSS_COMPILE_COMPAT=arm-linux-gnueabi- \
  -j"$THREADS" 2>&1 | tail -20

IMG="out/arch/arm64/boot/Image.gz-dtb"
[ -f "$IMG" ] || { echo "!! Image.gz-dtb tidak dihasilkan — cek error di atas"; exit 1; }

### ============================ 6. OUTPUT KE AK3 ============================ ###
if [ -d "$AK3_TEMPLATE" ]; then
  cp "$IMG" "$AK3_TEMPLATE/Image.gz-dtb"
  echo ">> Image.gz-dtb dicopy ke: $AK3_TEMPLATE"
  echo ">> Terakhir (di Git Bash Windows): cd '$AK3_TEMPLATE' && ./build_ak3.sh Image.gz-dtb"
else
  echo ">> Template AK3 tidak ditemukan di $AK3_TEMPLATE — Image tersimpan di:"
  echo "   $WORK/kernel/$IMG"
fi
echo ">> SELESAI: kernel $KSU_VARIANT siap di-flash."
