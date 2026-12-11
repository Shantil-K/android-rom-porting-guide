#!/usr/bin/env bash
# Unpack a Samsung AP_*.tar.md5 into raw images and print boot image parameters.
#
# Usage: unpack-samsung-fw.sh AP_xxx.tar.md5 OUTDIR
# Needs: tar, lz4, simg2img (android-sdk-libsparse-utils), file,
#        unpack_bootimg (AOSP: system/tools/mkbootimg, or `m unpack_bootimg`), optional avbtool.
set -euo pipefail

ap="${1:?AP tar.md5}"; out="${2:?output dir}"
mkdir -p "$out/raw" "$out/boot" "$out/recovery"

echo "[*] Contents:"; tar -tvf "$ap"
tar -xf "$ap" -C "$out/raw"
cd "$out/raw"

for f in *.lz4; do
  [ -e "$f" ] || continue
  echo "[*] lz4 -d $f"; lz4 -dqf "$f" "${f%.lz4}" && rm -f "$f"
done

for f in *.img.ext4 *.img; do
  [ -e "$f" ] || continue
  if file "$f" | grep -q "Android sparse image"; then
    echo "[*] simg2img $f"; simg2img "$f" "${f%%.*}.raw.img" && rm -f "$f"
  fi
done

echo; echo "[*] Image types:"; file ./* | sed 's|^\./||'

for b in boot recovery; do
  if [ -f "$b.img" ] && command -v unpack_bootimg >/dev/null; then
    echo; echo "[*] $b.img mkbootimg args:"
    unpack_bootimg --boot_img "$b.img" --out "../$b" --format=mkbootimg | tee "../$b/mkbootimg-args.txt"
    command -v avbtool >/dev/null && avbtool info_image --image "$b.img" 2>/dev/null | tee "../$b/avb.txt" || true
  fi
done

cat <<EOF

[*] Done. Mount raw ext4 images read-only to inspect, e.g.:
    mkdir -p $out/mnt/vendor && sudo mount -o ro,loop $out/raw/vendor.raw.img $out/mnt/vendor
    (use fsck.erofs --extract for EROFS images, lpunpack for super.raw.img)
EOF
