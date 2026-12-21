#!/usr/bin/env bash
# setup_root.sh — Integrasi root solution ke kernel source 4.4 (lavender/sdm660).
# Jalankan di ROOT direktori kernel source (yang ada Makefile, arch/, drivers/).
# Usage: ./setup_root.sh <sukisu|resukisu|backslash|ksunext|apatch|clean> [ref]
set -eu

VARIANT="${1:-}"
REF="${2:-}"
[ -f Makefile ] && [ -d drivers ] || { echo "!! Jalankan di root kernel source"; exit 1; }

echo "== Kernel version =="
head -n4 Makefile | grep -E '^(VERSION|PATCHLEVEL)' | tr '\n' ' '; echo

apply_kconfig() {  # idempotent: pastikan CONFIG_KSU masuk drivers/Kconfig & Makefile
  grep -q "source \"drivers/kernelsu/Kconfig\"" drivers/Kconfig 2>/dev/null || \
    echo 'source "drivers/kernelsu/Kconfig"' >> drivers/Kconfig
  grep -q "kernelsu" drivers/Makefile 2>/dev/null || \
    echo 'obj-$(CONFIG_KSU) += kernelsu/' >> drivers/Makefile
}

case "$VARIANT" in
  sukisu)  # SukiSU-Ultra builtin, port Non-GKI (<5.10) w/ SELinux hide + SUSFS bawaan
    URL="https://raw.githubusercontent.com/xiziya/SukiSU_Non-GKI/builtin/kernel/setup.sh"
    curl -LSs "$URL" | sh -s -- ${REF:---}
    apply_kconfig
    ;;
  resukisu)  # ReSukiSU (fork SukiSU, fokus Non-GKI + multi manager)
    URL="https://raw.githubusercontent.com/rsuntk/ReSukiSU/main/kernel/setup.sh"
    curl -LSs "$URL" | sh -s -- ${REF:--}
    apply_kconfig
    ;;
  backslash)  # backslashxx/KernelSU — manual hook murni (pola KSU_BACKSLASH Halland)
    URL="https://raw.githubusercontent.com/backslashxx/KernelSU/next/kernel/setup.sh"
    curl -LSs "$URL" | sh -s -- ${REF:--}
    apply_kconfig
    ;;
  ksunext)  # KernelSU-Next legacy (untuk <=4.14)
    URL="https://raw.githubusercontent.com/KernelSU-Next/KernelSU-Next/legacy/kernel/setup.sh"
    curl -LSs "$URL" | sh -s -- ${REF:--}
    apply_kconfig
    ;;
  apatch)  # TANPA integrasi source — APatch inject via kptool saat instalasi.
    echo "[i] APatch tidak butuh patch source. Cukup defconfig:"
    echo "    CONFIG_KALLSYMS=y + CONFIG_KALLSYMS_ALL=y  (wajib, tanpa ini kptool gagal)"
    ;;
  clean)
    echo "[i] Varian bersih tanpa root."
    ;;
  *)
    echo "Usage: $0 <sukisu|resukisu|backslash|ksunext|apatch|clean> [ref]"
    exit 1
    ;;
esac

# --- Wajib untuk semua varian KSU-family & APatch: KALLSYMS ---
DEF=$(find arch/arm64/configs -name '*lavender*' | head -1)
[ -n "$DEF" ] && grep -q "CONFIG_KALLSYMS_ALL=y" "$DEF" || \
  echo "[!] CEK MANUAL: pastikan defconfig lavender punya CONFIG_KALLSYMS=y & CONFIG_KALLSYMS_ALL=y"

echo "[OK] Varian '$VARIANT' siap. Lanjut: make O=out lavender_defconfig && make O=out -j\$(nproc)"
