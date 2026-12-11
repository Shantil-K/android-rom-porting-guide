#!/usr/bin/env bash
# Prints the facts you need before porting a ROM, read from a phone connected with adb.
# Usage: ./device-info.sh  > my-device.txt
set -uo pipefail

command -v adb >/dev/null || { echo "adb not found — install platform-tools" >&2; exit 1; }
adb get-state >/dev/null 2>&1 || { echo "No device. Enable USB debugging and accept the prompt." >&2; exit 1; }

prop() { adb shell getprop "$1" | tr -d '\r'; }

row() { printf '%-32s %s\n' "$1" "$2"; }

echo "== Identity =="
row "Model"               "$(prop ro.product.model)"
row "Codename (device)"   "$(prop ro.product.device)"
row "Vendor device"       "$(prop ro.product.vendor.device)"
row "Manufacturer"        "$(prop ro.product.manufacturer)"
row "Build fingerprint"   "$(prop ro.build.fingerprint)"

echo; echo "== Hardware =="
row "Board platform"      "$(prop ro.board.platform)"
row "Hardware"            "$(prop ro.hardware)"
row "CPU ABI list"        "$(prop ro.product.cpu.abilist)"
row "Kernel"              "$(adb shell uname -r | tr -d '\r')"
row "Screen size"         "$(adb shell wm size | tr -d '\r')"
row "Screen density"      "$(adb shell wm density | tr -d '\r')"

echo; echo "== Android / Treble =="
row "Android version"     "$(prop ro.build.version.release)"
row "SDK"                 "$(prop ro.build.version.sdk)"
row "First API level"     "$(prop ro.product.first_api_level)"
row "Treble enabled"      "$(prop ro.treble.enabled)"
row "VNDK version"        "$(prop ro.vndk.version)"
row "Vendor SDK"          "$(prop ro.vendor.build.version.sdk)"

echo; echo "== Partitions =="
row "System-as-root"      "$(prop ro.build.system_root_image)"
row "Dynamic partitions"  "$(prop ro.boot.dynamic_partitions)"
slot="$(prop ro.boot.slot_suffix)"
row "A/B slot suffix"     "${slot:-<none> (A-only)}"
row "Verified boot state" "$(prop ro.boot.verifiedbootstate)"
row "Bootloader"          "$(prop ro.bootloader)"

echo; echo "== Partition names (may need root) =="
adb shell ls /dev/block/by-name/ 2>/dev/null | tr -d '\r' \
  || adb shell 'ls /dev/block/platform/*/by-name/' 2>/dev/null | tr -d '\r' \
  || echo "Not readable without root."

echo; echo "== Vendor fstab (copy this into your tree) =="
adb shell 'cat /vendor/etc/fstab.*' 2>/dev/null | tr -d '\r' || echo "Not readable."
