# 09 — Build & iterate

## 9.1 Lunch target

```bash
source build/envsetup.sh
lunch                                   # lists choices on your branch
lunch lineage_a50s-userdebug            # older branches
lunch lineage_a50s-<release>-userdebug  # branches with release configs (see build/release/ and vendor/lineage/build/release/)
breakfast a50s                          # Lineage helper: resolves release + fetches lineage.dependencies
```

Always `userdebug` during bring-up: adbd as root, `adb remount`, debuggable.

## 9.2 Targets

```bash
m bacon                  # full flashable zip (Lineage)
m bootimage              # boot.img (kernel/ramdisk/dtb)
m recoveryimage
m dtboimage
m systemimage            # system.img
m vendorimage            # vendor.img (full vendor build only)
m <module>               # single module, e.g. android.hardware.light-service.samsung
m installclean           # wipe installed files, keep intermediates (after removing modules / switching products)
m check-vintf-all        # VINTF consistency
m selinux_policy         # compile policy only — fast way to test .te edits
```

## 9.3 Fast iteration on device

`userdebug` + AVB disabled lets you remount and push:

```bash
adb root && adb disable-verity    # once (may be a no-op with AVB off); reboot
adb root && adb remount           # overlayfs on Android 10+
m android.hardware.foo-service.samsung
adb sync vendor                   # pushes everything changed under $OUT/vendor
adb shell stop && adb shell start # restart framework; or kill the specific HAL
```

For a single library: `adb push $OUT/vendor/lib64/libfoo.so /vendor/lib64/` then kill
its users. For init `.rc` or fstab changes: reboot. For kernel: `m bootimage` +
`heimdall flash --BOOT $OUT/boot.img`.

For sepolicy without reflashing the whole system, reflash only the image that contains
the changed policy (vendor policy → vendorimage; with prebuilt vendor, system).

## 9.4 Build failure triage

Always find the **first** failure:

```bash
grep -nE "^FAILED:|error:" out/error.log | head
```

| Error | Meaning / fix |
|---|---|
| `Cannot locate config makefile for product "lineage_a50s"` | `AndroidProducts.mk` path/name mismatch, or file not under `device/*/*/` |
| `No rule to make target '…/vendor/samsung/a50s/…'` | Blob listed but missing: re-extract or fix list |
| `module "X" variant "android_vendor…": depends on undefined module "Y"` | Removed/renamed module on this branch; find replacement (`grep -rn '"Y"' --include=Android.bp`) |
| `ELF prebuilts … has unknown dependencies` / `check_elf_file` | Blob NEEDs a lib not provided; add it, add `;DISABLE_CHECKELF` only if truly provided at runtime |
| `… violates neverallow` | Policy too broad (ch. 08) |
| `VINTF … incompatible` | Manifest/matrix mismatch (ch. 06.4) |
| `Image too large` / `out of space` | Partition size wrong or too many apps; check `BOARD_*_PARTITION_SIZE`, reduce prebuilt apps, `BOARD_SYSTEMIMAGE_JOURNAL_SIZE := 0`, `ext4` reserved blocks `BOARD_EXT4_SHARE_DUP_BLOCKS := true` |
| `Build is not supported for this ARCH` (kernel) / clang errors | Kernel toolchain knobs (ch. 05.2) |
| `Killed` | OOM (often the Java/metalava or LTO link steps): add swap/zram, lower `-j`; more memory is the only real fix |
| `PRODUCT_COPY_FILES … ignored` with `BUILD_BROKEN_*` errors | Copying an ELF/apk via COPY_FILES is disallowed; make it a prebuilt module |

`BUILD_BROKEN_*` flags (e.g. `BUILD_BROKEN_DUP_RULES`, `BUILD_BROKEN_ELF_PREBUILT_PRODUCT_COPY_FILES`)
exist as escape hatches; use them to unblock, then remove them.

## 9.5 Reproducibility

- `repo manifest -r -o manifests/$(date +%F).xml` per working build.
- Tag your device/common/kernel/vendor repos at each release.
- ccache: `export USE_CCACHE=1 CCACHE_EXEC=$(command -v ccache); ccache -M 50G`.
