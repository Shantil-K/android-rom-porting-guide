# 12 — Uprev: newer Android on an old vendor

The A50s vendor is Android 11 (VNDK 30, launched API 28, kernel 4.14). Each Android
release adds requirements; here's how to work through a branch jump. Do **one** Android
version at a time.

## 12.1 Process

1. Get the current branch fully working and tagged.
2. On the new branch, rebase your trees on the sister/common trees' new branch if they
   exist — someone may already have solved most of the below.
3. Build. Fix build-time breakage (renamed modules, removed BoardConfig variables,
   new `BUILD_BROKEN_*` checks). `grep` the AOSP release notes / Lineage changelog of
   `build/` and `vendor/lineage/` for removed variables.
4. Boot. Fix in the order of ch. 10.
5. Re-run the full works-matrix and deep-sleep test.

## 12.2 Known areas that break

### VNDK

- The vendor's libraries link against VNDK-30 libs from system. The system must ship
  the v30 VNDK snapshot (APEX `com.android.vndk.v30`): `PRODUCT_EXTRA_VNDK_VERSIONS := 30`.
- Android 15 deprecated VNDK for new devices; old-vendor devices still rely on the
  prebuilt VNDK APEX of their version. Check on your branch that
  `prebuilts/vndk/v30` exists and how `PRODUCT_EXTRA_VNDK_VERSIONS` /
  `BOARD_VNDK_VERSION` are handled (some variables were removed — the build tells you).
- Libs that moved out of VNDK or changed ABI: handled with versioned copies
  (`libfoo-v30.so`/`-v32`) and `--replace-needed` (ch. 07.4).

### FCM level / HAL deprecation

- Each Android release drops the oldest framework compatibility matrices. If your
  manifest's `target-level` is no longer supported, raise it — and then every HAL
  required at the new level must be served at an accepted version.
- Old HIDL versions get dropped from the framework matrix over time
  (e.g. old `health@2.0`, `light@2.0`, `vibrator@1.x`, `power@1.x`, `thermal@1.0`,
  `gatekeeper@1.0`/`keymaster@3.0`, `wifi@1.x`, `audio@6.0`, mapper versions). Options:
  replace with open-source AIDL implementations (Lineage `hardware/samsung` and AOSP
  default impls cover lights, vibrator, power, health, usb, thermal), or keep the stock
  HAL and declare it via `DEVICE_FRAMEWORK_COMPATIBILITY_MATRIX_FILE` if the framework
  still has a client that speaks that version.
- Keymaster 3/4 on Samsung TEE: newer Android expects KeyMint; Keymaster 4.x is still
  accepted via the compatibility layer on older vendors — if keystore fails, check the
  `keystore2` logs and the security patch props (`ro.vendor.build.security_patch` must
  match what the TA expects).

### Kernel

- See ch. 05.6. The BPF requirement is the big one around Android 12–13 for 4.14
  kernels; then binder, freezer, fs-encryption v2/inline crypto, f2fs features.
- `PRODUCT_OTA_ENFORCE_VINTF_KERNEL_REQUIREMENTS := false` stops the OTA/VINTF check from
  rejecting the old kernel, but runtime behaviour still needs the features.

### Partitions & build system

- System-as-root on A-only (`BOARD_BUILD_SYSTEM_ROOT_IMAGE`) was removed from AOSP
  (Android 14). Devices that launched SAR on A-only need a workaround: build a
  ramdisk-based first-stage init in `boot.img` (as on 2SI devices), which requires the
  bootloader to load the ramdisk and the kernel cmdline not to force `skip_initramfs`.
  Study how other A-only SAR Samsung devices were moved forward (look at Exynos 9810/9820
  Lineage trees' history around their Android 14 bring-up).
- Release configs and `lunch` format change (ch. 09.1).
- `extract-files` moved to Python (ch. 07.1).
- New `BUILD_BROKEN_*` checks: fix the cause, don't just flip the flag.

### SELinux

- Platform policy changes types/attributes; vendor policy built from source is
  recompiled each branch, so most breakage shows up as build errors (removed
  types, new neverallows). Prebuilt vendor policy needs the compat mapping for its
  version (ch. 08.5).

### Blobs

- Symbols removed from libc++/libutils/libbinder/libgui/libui → shims.
- 32-bit only blobs: newer Android is still multilib for phones but some modules went
  64-only; check `compile_multilib` of the AIDL/HIDL libs your 32-bit blobs need.

## 12.3 Keeping the delta reviewable

Keep a `UPREV-NOTES.md` in your device tree listing every shim, fixup, BUILD_BROKEN flag
and framework patch with the reason and the commit that introduced the need. On each
uprev, walk the list and delete what's no longer necessary.
