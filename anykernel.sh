# AnyKernel3 Ramdisk Mod Script
# osm0sis @ xda-developers
# Template KuyStore-style — Lavender (Redmi Note 7) — Android 10/11
# Kernel-only swap: ramdisk TIDAK disentuh => risiko bootloop minimal.

## AnyKernel setup
# begin properties
properties() { '
kernel.string=YourKernel X1.0 for Redmi Note 7 (lavender)
do.devicecheck=1
do.modules=0
do.cleanup=1
do.cleanuponabort=0
device.name1=lavender
supported.versions=10 - 11
supported.patchlevels=
'; } # end properties

# shell variables
block=/dev/block/bootdevice/by-name/boot;
is_slot_device=0;
ramdisk_compression=auto;
# PATCH_VBMETA_FLAG tidak perlu: kita tidak menyentuh vbmeta/dm-verity.

## AnyKernel methods (DO NOT CHANGE)
. tools/ak3-core.sh;

## AnyKernel file attributes
## (kosong: tidak ada file tambahan yang di-flash)

## AnyKernel install
dump_boot;

# begin ramdisk changes
# (Sengaja kosong. JANGAN echo >> init.rc di sini —
#  re-flash berulang menumpuk baris duplikat & bisa bikin init gagal parse.)
# end ramdisk changes

write_boot;
## end install
