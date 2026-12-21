# AnyKernel3 Template — Lavender (Redmi Note 7), Android 10/11

Template flashable kernel-only, pola KuyStore (Kage/perf) — tanpa init hijack,
tanpa edit init.rc. Kompatibel Magisk / KernelSU / SukiSU / ReSukiSU karena
yang di-swap hanya kernel + dtb; root solution mengikuti binary yang Anda build.

## Isi
- `anykernel.sh`  — installer (devicecheck=1, versi 10–11, non-slot boot)
- `build_ak3.sh`  — pack zip + generate `banner` & `.metadata` otomatis dari binary
- `META-INF/`, `tools/` — dari AK3 teruji (zip Kage x3.0, update-binary stock)

## Build kernel (source base rekomendasi)
| Base | Repo | Catatan |
|---|---|---|
| **Nyxcorn/Nyxion 4.4** | github.com/Sa-Sajjad/kernel_xiaomi_lavender | Base asli KukuBima; proven A10–13, ada KSU |
| Nexus CAF 4.4 | github.com/projects-nexus/nexus_kernel_xiaomi_lavender | Ada folder KernelSU in-tree |
| Rain 4.4.241 | github.com/ryan-andri/android_kernel_xiaomi_lavender | Paling bersih, tapi AOSP-A10 only, no MIUI |

## Varian root (pilih saat build, cukup satu kernel base)

```
./setup_root.sh <variant>   # dijalankan di root kernel source
```

| Varian | Driver | Catatan |
|---|---|---|
| `sukisu` | SukiSU-Ultra `builtin` (port xiziya/SukiSU_Non-GKI) | Rekomendasi utama utk 4.4: manual hook + SUSFS bawaan + SELinux hide |
| `resukisu` | ReSukiSU | SukiSU fork, fokus Non-GKI & multi manager |
| `backslash` | backslashxx/KernelSU | Manual hook murni — pola yang dipakai Halland/KuyStore |
| `ksunext` | KernelSU-Next `legacy` | Satu-satunya jalur KSU resmi utk <=4.14 (KSU v1.0+ drop non-GKI) |
| `apatch` | — (tanpa patch source) | APatch inject via kptool saat patch boot.img; kernel hanya wajib `CONFIG_KALLSYMS=y` + `CONFIG_KALLSYMS_ALL=y` |
| `clean` | — | Tanpa root |

Catatan penting:
- KSU official (tiann) v1.0+ tidak lagi support non-GKI; utk 4.4 kunci di v0.9.5 atau pakai fork di atas.
- Varian KSU-family butuh: `CONFIG_KSU=y`, `CONFIG_KSU_MANUAL_HOOK=y` (4.4),
  `CONFIG_KPM=y` (utk modul KPM SukiSU), `CONFIG_KALLSYMS=y`, `CONFIG_KALLSYMS_ALL=y`.
- APatch & varian KSU TIDAK boleh aktif bersamaan di satu binary — root double
  hook syscall = konflik. Pilih satu saat build; pengguna pilih manager-nya
  sesuai varian kernel yang di-flash.
- Setelah ganti varian, jalankan `make O=out mrproper` agar config lama tidak bocor.

Build di WSL2 (bash):
```
export PATH=...clang/bin:$PATH
make O=out lavender_defconfig
make O=out -j$(nproc) CC=clang CROSS_COMPILE=aarch64-linux-gnu- CROSS_COMPILE_COMPAT=arm-linux-gnueabi-
# hasil: out/arch/arm64/boot/Image.gz-dtb
```

## Pack flashable
```
./build_ak3.sh /path/out/arch/arm64/boot/Image.gz-dtb
```
Versi Linux, banner, dan .metadata terisi otomatis dari binary — tidak akan
pernah basi seperti `.metadata` Halland yang lama.

## Flash & uji
1. Recovery (OrangeFox) → flash zip → cek output "Installing... Done".
2. Boot pertama: cek `uname -a`, `su`, dan log `dmesg | grep -i susfs` bila ada.
3. Selalu punya fallback: simpan boot.img stock / TWRP backup boot sebelum flash.
