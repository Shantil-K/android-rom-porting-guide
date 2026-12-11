# 03 — Choosing a strategy

There are three levels of "port". Go through them in order; each de-risks the next.

## Level 1 — GSI on stock vendor (hours)

Flash a phh/TrebleDroid-based GSI (`arm64`, system-as-root) on the latest stock
firmware. It tells you, without compiling anything, how much of the stock vendor works
with a modern AOSP system. Write a matrix of what works. That matrix is the baseline
for level 2 — anything broken here is a vendor/kernel/Samsung-ism, not a tree mistake.

Read the TrebleDroid/phh source for your device's issues: the `treble_app` and
`device/phh/treble` repos contain workarounds for Samsung (e.g. Samsung audio HAL,
Samsung fingerprint, brightness scaling, refresh-rate props). Each workaround is a
hint about what your tree will need.

## Level 2 — System-only build on the stock vendor image (days)

Build your ROM with your device tree but **ship the stock vendor partition untouched**:

```make
BOARD_PREBUILT_VENDORIMAGE := $(DEVICE_PATH)/prebuilt/vendor.img
# and don't build vendor modules: keep PRODUCT_PACKAGES to system-side packages
```

Pros: no blob list, no vendor sepolicy work, vendor HAL set is exactly what stock had.
Cons: you can't change vendor init scripts/fstab/props (beyond overlays from system),
you're tied to the stock VINTF target-level, and the stock vendor sepolicy must stay
compatible with your platform policy. It's ideal for first boot and to prove the kernel,
fstab and boot image are right.

## Level 3 — Full vendor build from blobs (weeks)

The LineageOS-standard approach: the vendor partition is **built** from extracted blobs
plus open-source HALs (from `hardware/samsung`, `hardware/samsung_slsi-linaro`, AOSP).
You control everything: sepolicy, init, HAL versions, props. Required for an
official-quality port and for moving to newer Android versions (chapter 12).

## Choosing the Android branch

| Your situation | Start with |
|---|---|
| A tree exists for your device on branch X | X, unmodified. Get it booting before changing anything |
| Only sister-device trees exist | The branch they're on |
| Starting from scratch | The Android version that is closest above your vendor's VNDK (vendor 30 → Android 11/12 → LineageOS 18.1/19.1), then uprev |

Jumping straight to the newest LineageOS on a VNDK-30 vendor with a 4.14 kernel is
possible but stacks every uprev problem (chapter 12) on top of every bring-up problem.

## Reusing other trees

For Exynos 9611 the sister devices are A51 (4G), M21, M31, M31s, F41, M30s, M21s, Tab S6
Lite (SM-P610/P615), XCover Pro. The A50 (Exynos 9610) is close too. Community work for
these exists (e.g. the Exynos9611Development GitHub organisation and the kernels and
trees linked from XDA ROM threads for those phones). Typical structure:

```
device/samsung/universal9611-common   ← SoC-wide: BoardConfigCommon, common.mk,
                                          sepolicy, HAL selection, overlays
device/samsung/a50s                   ← device: partition sizes, panel, camera,
                                          fingerprint, NFC, overlays, props
vendor/samsung/universal9611-common   ← shared blobs
vendor/samsung/a50s                   ← device blobs
kernel/samsung/universal9611          ← one kernel, per-device defconfig
hardware/samsung                      ← LineageOS Samsung HALs
```

When you adapt a sister device:

1. Keep the common tree **unmodified** where possible; send fixes upstream.
2. Diff the sister's stock vendor against yours:
   `diff -rq sister_ven/ ven/ | sort` and `diff <(ls sister_ven/lib64) <(ls ven/lib64)`.
   The diff is your to-do list (camera sensors, fingerprint sensor vendor, NFC chip,
   panel driver, audio amp).
3. Diff the sister's stock `build.prop`s and `manifest.xml` against yours.
4. Diff the defconfigs in the kernel: `scripts/diffconfig a51_defconfig a50s_defconfig`.
