# 7. Device tree, kernel and vendor blobs — the actual porting

This is the hard part and where 90% of your time goes. There are three situations:

| Situation | What you do |
|---|---|
| **A.** A tree for your device exists for your chosen ROM/branch | Use it as-is (chapter 6). Skip to chapter 8. |
| **B.** A tree exists for your device but for another ROM or Android version | **Adapt** it (7.2). |
| **C.** Only a sister device (same SoC) has a tree | **Port** it to your device (7.3). |
| **D.** Nothing exists | Write it from scratch from a sister-SoC tree and stock firmware (7.4). Very hard — do B or C first. |

## 7.1 Anatomy of a device tree

See `templates/device_samsung_a50s/` for a commented skeleton. The key files:

| File | Purpose |
|---|---|
| `AndroidProducts.mk` | Lists your product makefiles and lunch targets. |
| `lineage_<codename>.mk` | The product: name, brand, model; inherits common config and `device.mk`. |
| `device.mk` | *What* goes into the build: packages, HALs, config files, overlays, props. |
| `BoardConfig.mk` | *How* to build: CPU arch, kernel config, partition sizes, filesystem types, recovery, AVB, sepolicy dirs. |
| `extract-files.sh` / `setup-makefiles.sh` | Copy blobs from stock firmware into `vendor/…` and generate its makefiles. |
| `proprietary-files.txt` | The list of blobs to extract. |
| `sepolicy/` | Device SELinux rules. |
| `overlay/` | Resource overlays (screen rounded corners, brightness levels, config_*.xml…). |
| `rootdir/` | `init.*.rc` and `fstab.*` files (how partitions mount, services start). |
| `manifest.xml`, `compatibility_matrix.xml` | HAL (VINTF) manifests. |
| `*.prop` | System properties. |
| `lineage.dependencies` | Other repos this tree needs. |

## 7.2 Situation B: adapting a tree from another ROM

Example: you found `device/samsung/a50s` for crDroid but want LineageOS.

1. Rename the product makefile, e.g. `crdroid_a50s.mk` → `lineage_a50s.mk`.
2. Inside, change `PRODUCT_NAME := crdroid_a50s` → `lineage_a50s`, and the inherit line
   to `vendor/lineage/config/common_full_phone.mk`.
3. Update `AndroidProducts.mk` to point at the new file and lunch target.
4. Remove ROM-specific flags you don't recognise (grep the ROM's `vendor/` tree to see
   what a flag does: `grep -rn FLAG_NAME vendor/`).

## 7.3 Situation C: porting from a sister device

Example: the Galaxy M31 (`m31`, same Exynos 9611) has a LineageOS tree; you have the A50s.

1. Clone the sister's **common** tree as-is (`universal9611-common`) — it's shared hardware.
2. Copy the sister's **device** tree and rename everything:
   ```bash
   cp -r device/samsung/m31 device/samsung/a50s
   cd device/samsung/a50s
   grep -rl m31 . | xargs sed -i 's/m31/a50s/g'
   grep -rli "SM-M315" . # fix model numbers by hand
   ```
3. Compare **differences in hardware** between the two phones (spec sheets + stock
   firmware): display panel, resolution/DPI, camera sensors, fingerprint (A50s:
   under-display optical), NFC, battery, partition sizes. Each difference = something to
   change.
4. **Partition sizes** in `BoardConfig.mk` must match *your* phone. Read them from the
   stock device:
   ```bash
   adb shell su -c "cat /proc/partitions"          # sizes in 1K blocks
   adb shell su -c "ls -l /dev/block/by-name/"     # name → block device
   ```
   Or from the stock firmware's PIT file (Odin package) / `lpdump` for super devices.
5. **fstab**: copy your stock `/vendor/etc/fstab.<hardware>` and adapt.
6. Extract **your** blobs (7.5) — never use another phone's camera/fingerprint blobs.

## 7.4 Kernel

1. Download Samsung's source from https://opensource.samsung.com (search `SM-A507F`).
   Or reuse a maintained kernel repo for your SoC from the trees you found.
2. Find the defconfig: `arch/arm64/configs/` — Samsung's README_Kernel.txt in the
   archive states which one (e.g. `exynos9611-a50sxx_defconfig`).
3. In `BoardConfig.mk`:
   ```make
   TARGET_KERNEL_SOURCE := kernel/samsung/universal9611
   TARGET_KERNEL_CONFIG := exynos9611-a50sxx_defconfig
   ```
4. Newer Android versions require kernel features Samsung's kernel may lack. Android's
   requirements: https://source.android.com/docs/core/architecture/kernel — check
   `android-base.config` for your Android version. Typical fixes are cherry-picking
   commits from maintained kernels for the same SoC.
5. Test the kernel alone first:
   ```bash
   export ARCH=arm64
   make O=out exynos9611-a50sxx_defconfig
   make O=out -j$(nproc)
   ```
   (cross-compiler setup is described in Samsung's README in the source archive).
6. Prebuilt kernel fallback: you can initially boot with the stock kernel by setting
   `TARGET_PREBUILT_KERNEL` (and prebuilt dtb/dtbo). Good for first boot; fix later.

## 7.5 Vendor blobs

1. Get your stock firmware (`AP_*.tar.md5`).
2. Unpack `system.img.ext4.lz4` / `vendor.img.ext4.lz4` (or `super.img.lz4`):
   ```bash
   tar -xf AP_*.tar.md5
   lz4 -d vendor.img.ext4.lz4 vendor.img.sparse
   simg2img vendor.img.sparse vendor.img       # from android-sdk-libsparse-utils
   mkdir vendor_mnt && sudo mount -o ro vendor.img vendor_mnt
   ```
   For `super.img`: `simg2img` it, then `lpunpack super.raw out/` (from AOSP's `lpunpack`).
3. Set up a dump folder like the phone's layout (`system/`, `vendor/`, …).
4. Run the tree's extractor against it:
   ```bash
   cd device/samsung/a50s
   ./extract-files.sh /path/to/dump
   ```
   This reads `proprietary-files.txt`, copies each listed file into `vendor/samsung/a50s/`
   and generates the vendor makefiles.
5. Missing-blob errors at build or runtime (`dlopen failed: library "libfoo.so" not found`)
   → add the file to `proprietary-files.txt`, re-extract, rebuild.

## 7.6 SELinux strategy

1. First boot: build with SELinux **permissive** (`BOARD_KERNEL_CMDLINE += androidboot.selinux=permissive`).
2. Once things work, collect denials: `adb logcat | grep avc` / `adb shell dmesg | grep avc`.
3. Write rules in `sepolicy/vendor/*.te` (the `audit2allow` tool can draft them — review
   each one, don't blindly allow everything).
4. Go back to **enforcing** before you share builds with anyone.
