# 07 — Proprietary blobs

## 7.1 extract-utils

LineageOS's `tools/extract-utils/` turns a list of files into `vendor/<oem>/<device>/`
with an `Android.bp`/`Android.mk` and `<device>-vendor.mk`.

- Branches up to lineage-21: bash `extract-files.sh` + `setup-makefiles.sh` sourcing
  `tools/extract-utils/extract_utils.sh`.
- lineage-22+: Python `extract-files.py` using `extract_utils` Python modules; fixups
  are declared as Python objects.

Run from the device tree against a dump directory (or directly against the device with
`adb` if rooted, or against a firmware zip on newer extract-utils):

```bash
./extract-files.sh ~/recon/fw/dump        # dump/ containing system/, vendor/, product/…
./extract-files.py ~/recon/fw/dump
```

Make a dump directory shaped like the device:

```bash
mkdir -p dump && sudo cp -a fw/sys/. dump/ && sudo cp -a fw/ven/. dump/vendor/
sudo chown -R $USER dump
```

## 7.2 `proprietary-files.txt` syntax

```
# plain: copy as-is
vendor/lib64/libexynoscamera3.so

# rename on copy: src:dst
vendor/etc/wifi/bcmdhd_sta.bin:vendor/etc/wifi/bcmdhd_sta.bin_b0

# leading '-': generate a prebuilt module (needed for apps, libs used by modules, ELF checks)
-vendor/app/SamsungFoo/SamsungFoo.apk;PRESIGNED

# pin to a specific firmware version (sha1 of the stock file, then optional sha1 after fixup)
vendor/lib64/libsensorlistener.so|a1b2c3…
vendor/lib64/libfoo.so|<stock-sha1>|<fixed-sha1>

# options (after ';'): PRESIGNED, OVERRIDES=<module>, SYMLINK=<path>, MODULE_SUFFIX=<s>,
# DISABLE_CHECKELF, FIX_SONAME, FIX_XML, REQUIRED=<mods>, …   (check your branch's extract_utils)
```

Organise by subsystem with comments, and pin everything once it works so a later
extraction from a different firmware can't silently change behaviour.

## 7.3 Building the list

1. Start with the sister device's list. Remove what doesn't exist in your dump:
   ```bash
   grep -vE '^\s*(#|$)' proprietary-files.txt | sed 's/^-//;s/[;|:].*//' |
     while read f; do [ -e dump/$f ] || echo "MISSING $f"; done
   ```
2. For each HAL you keep from stock: the service binary, its `.rc`, its VINTF
   fragment (if not in your manifest), and the full NEEDED closure **inside vendor**
   (ch. 01.7).
3. Firmware files: `ven/firmware/*` and whatever `request_firmware` names show up in
   `dmesg` on stock (`grep -i firmware dmesg`).
4. Config files the blobs open: `strings libfoo.so | grep -E '^/(vendor|system|data)/'`.
5. On boot, iterate: `adb logcat | grep -E 'dlopen failed|cannot locate symbol|CANNOT LINK'`
   and `dmesg | grep -i 'firmware.*failed'`.

## 7.4 Blob fixups

Blobs compiled against an old system break on a newer one. Fix them at extraction time
so the fix is reproducible.

Bash (≤ lineage-21):

```bash
function blob_fixup() {
    case "${1}" in
        vendor/lib64/libexynoscamera3.so)
            [ "$2" = "" ] && return 0
            # library renamed/removed on newer Android: point to a VNDK-versioned copy
            "${PATCHELF}" --replace-needed libutils.so libutils-v32.so "${2}"
            ;;
        vendor/lib*/libsec-ril.so)
            [ "$2" = "" ] && return 0
            # add a shim that provides removed symbols
            "${PATCHELF}" --add-needed libshim_ril.so "${2}"
            ;;
        vendor/bin/hw/android.hardware.gnss@2.0-service)
            [ "$2" = "" ] && return 0
            # binary string patch: avoid opening a Samsung-only system path
            sed -i 's|/system/etc/gps|/vendor/etc/gps|g' "${2}"   # same length only!
            ;;
        vendor/etc/init/*.rc)
            [ "$2" = "" ] && return 0
            sed -i '/^\s*seclabel u:r:.*_samsung:s0/d' "${2}"
            ;;
        *) return 1 ;;
    esac
    return 0
}
```

Python (lineage-22+), roughly:

```python
blob_fixups: blob_fixups_user_type = {
    'vendor/lib64/libexynoscamera3.so': blob_fixup()
        .replace_needed('libutils.so', 'libutils-v32.so'),
    'vendor/lib64/libsec-ril.so': blob_fixup()
        .add_needed('libshim_ril.so'),
    ('vendor/etc/init/foo.rc'): blob_fixup()
        .regex_replace(r'.*seclabel.*\n', ''),
}
```

Common fixup operations:

| Problem | Fix |
|---|---|
| `CANNOT LINK EXECUTABLE … library "libX.so" not found` (lib moved/removed from VNDK) | `--replace-needed libX.so libX-vNN.so` (Lineage ships versioned copies of some libs from old VNDK prebuilts — grep `prebuilts/vndk` / `hardware/*` for `-v3` names on your branch), or extract the lib from stock into vendor |
| `cannot locate symbol "_ZN…"` | Write a shim lib exporting it (7.5) and `--add-needed` it |
| Blob depends on a Samsung system lib (`libsemnativecarrierfeature.so`, `libsecnativefeature.so`…) | Extract it into vendor and fix its own deps, or shim the few functions used |
| Hardcoded `/system/...` path | `sed` with same-length replacement, or symlink |
| Wrong SONAME after rename | `;FIX_SONAME` or `--set-soname` |
| XML version header rejected | `;FIX_XML` |
| APK signature | `;PRESIGNED` |

Find which symbols a blob imports that your build doesn't provide:

```bash
nm -D --undefined-only vendor/lib64/libfoo.so | c++filt | sort > need.txt
nm -D --defined-only out/target/product/a50s/system/lib64/libbar.so | c++filt | sort > have.txt
comm -23 need.txt have.txt
```

## 7.5 Shims

A shim is a tiny vendor library that provides symbols an old blob expects:

```cpp
// device/samsung/universal9611-common/libshims/ril_shim.cpp
// Example: an old blob imports  android::Parcel::writeString16(unsigned short const*, unsigned int)
// (mangled _ZN7android6Parcel13writeString16EPKDsj in the old ABI), which was removed/renamed.
// Provide the old symbol and forward to the current API.
#include <binder/Parcel.h>
#include <utils/String16.h>

extern "C" android::status_t _ZN7android6Parcel13writeString16EPKDsj(
        android::Parcel* thiz, const char16_t* str, size_t len) {
    return thiz->writeString16(str, len);
}
```

Get the exact mangled name from the error (`cannot locate symbol "…"`) and the old
signature from the AOSP history (`git log -S'<function>'` in the library's repo), then
write a forwarder with the same calling convention. Never guess a signature: a mismatch
compiles fine and corrupts the stack at runtime.

```bp
cc_library_shared {
    name: "libshim_ril",
    srcs: ["ril_shim.cpp"],
    shared_libs: ["libbinder", "libutils"],
    vendor: true,
    compile_multilib: "both",
}
```

Keep shims minimal and documented ("blob X calls Y removed in AOSP commit Z"); they are
the first thing to re-check on every uprev.

## 7.6 Prebuilt vendor image instead

For level-2 strategy (ch. 03): `BOARD_PREBUILT_VENDORIMAGE := …/vendor.img` (raw ext4).
You can still adjust things the vendor reads from system-owned locations, but any
change inside vendor means repacking the image — at that point move to blobs.
