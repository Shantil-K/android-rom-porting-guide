# 01 — Recon & firmware dissection

The device tree is a description of facts. Every one of those facts can be read from
the live device or the stock firmware. Collect them all before writing a line of
makefile, and keep the raw dumps in a `recon/` folder — you will grep them for weeks.

## 1.1 Live device (stock, before unlocking)

`scripts/device-info.sh > recon/device-info.txt` collects most of this. The important parts:

```bash
adb shell getprop > recon/props.txt          # everything; grep it later
adb shell cat /proc/cmdline                  # bootloader-passed cmdline (androidboot.*)
adb shell cat /proc/version                  # kernel version + compiler
adb shell cat /proc/partitions               # block devices + sizes (1 KiB units)
adb shell ls -l /dev/block/by-name/          # partition name → block node (path differs per SoC)
adb shell mount                              # what's mounted where, fs types, options
adb shell lshal                              # HIDL HALs registered (Android ≤ 13 vendor)
adb shell service list                       # AIDL/binder services
adb shell dumpsys SurfaceFlinger | head -80  # composer version, display modes
adb shell wm size; adb shell wm density
adb shell cat /sys/class/power_supply/battery/uevent   # battery nodes (health HAL)
adb shell ls /sys/class/leds /sys/class/backlight      # lights HAL nodes
adb shell dumpsys sensorservice | head -100            # sensor list (names, vendors)
adb shell dumpsys media.audio_policy | head -200       # audio devices/routes
adb shell pm list features                              # hardware features → permissions XMLs
```

Props that drive decisions:

| Prop | Use |
|---|---|
| `ro.product.first_api_level` | `PRODUCT_SHIPPING_API_LEVEL`; decides which VTS/kernel requirements apply (A50s: 28) |
| `ro.vndk.version` / `ro.vendor.build.version.sdk` | Vendor's VNDK level → which VNDK snapshot/APEX the system must carry (A50s Android 11 vendor: 30) |
| `ro.board.platform`, `ro.hardware` | `TARGET_BOARD_PLATFORM`, rc/fstab file suffixes (`init.<hardware>.rc`, `fstab.<hardware>`) |
| `ro.build.system_root_image`, `ro.boot.dynamic_partitions`, `ro.boot.slot_suffix` | Partition layout in BoardConfig |
| `ro.boot.hardware.revision`, `ro.boot.em.model` | Samsung revision/model; some HALs branch on them |
| `ro.crypto.type`, `ro.crypto.state` | FBE vs FDE |
| `ro.vendor.build.security_patch` | Needed so keymaster/keymint accept the system's patch level |

## 1.2 Getting the firmware

Download the **full** firmware (BL/AP/CP/CSC/HOME_CSC) for your exact model, CSC and
the **same build number** you'll pull the kernel source for (Settings → About → Software
information → Build number, e.g. `A507FXXU…`). Open-source downloaders that pull from
Samsung's FUS servers: Bifrost, samloader forks. Keep every version you use.

Layout of the AP tarball (list with `tar -tvf AP_*.tar.md5`; exact contents vary):

```
boot.img.lz4          kernel + ramdisk (+ dtb, depending on header version)
recovery.img.lz4      recovery kernel + ramdisk (+ recovery_dtbo)
dtbo.img.lz4          DT overlays (board revisions)
dtb.img.lz4           present on some Exynos devices as a separate partition
system.img.ext4.lz4   sparse ext4
vendor.img.ext4.lz4   sparse ext4
product.img.ext4.lz4  on some firmwares
vbmeta.img.lz4        AVB descriptors (newer firmwares)
userdata.img.ext4.lz4 preloads
meta-data/            fota.zip etc.
```

## 1.3 Unpacking

`scripts/unpack-samsung-fw.sh AP_*.tar.md5 recon/fw` automates this. By hand:

```bash
tar -xf AP_*.tar.md5 -C fw/
cd fw && for f in *.lz4; do lz4 -dm "$f"; done      # -m: multiple files
simg2img system.img.ext4 system.raw.img              # sparse → raw
simg2img vendor.img.ext4 vendor.raw.img
file *.raw.img                                       # confirm ext4 (or EROFS on newer devices)
mkdir sys ven && sudo mount -o ro,loop system.raw.img sys && sudo mount -o ro,loop vendor.raw.img ven
```

If the device has a `super` partition: `simg2img super.img super.raw && lpunpack super.raw out/`
(`lpunpack`/`lpdump` are built in AOSP: `m lpunpack lpdump`). `lpdump super.raw` also gives
you `BOARD_SUPER_PARTITION_SIZE`, group names and group sizes.

For EROFS images use `fsck.erofs --extract=dir img` (erofs-utils).

## 1.4 The boot image

```bash
# from AOSP: system/tools/mkbootimg/unpack_bootimg.py (or `m unpack_bootimg`)
unpack_bootimg --boot_img boot.img --out boot/ --format=mkbootimg
```

`--format=mkbootimg` prints the exact mkbootimg arguments — header version, base,
kernel/ramdisk/tags/dtb offsets, pagesize, cmdline, os_version/os_patch_level. These map
directly onto:

```make
BOARD_BOOT_HEADER_VERSION   BOARD_KERNEL_BASE      BOARD_KERNEL_PAGESIZE
BOARD_KERNEL_CMDLINE        BOARD_MKBOOTIMG_ARGS += --kernel_offset … --ramdisk_offset …
                                                   --tags_offset … --dtb_offset … --header_version …
```

Also look at:

- **Kernel image format**: `file boot/kernel` → `Image` vs `Image.gz` vs `Image.gz-dtb`
  → `BOARD_KERNEL_IMAGE_NAME`.
- **Ramdisk**: `lz4 -d boot/ramdisk ramdisk.cpio; cpio -idv < ramdisk.cpio`. On a
  system-as-root device that launched with Android 9 the boot ramdisk is often empty
  or only used by recovery — note whether `init` lives there.
- **dtb**: if the header is v2+, `boot/dtb` is present. Otherwise check for a `dtb`
  partition in the PIT.
- **AVB footer**: `avbtool info_image --image boot.img` — tells you whether the image is
  chained to vbmeta and its partition size.
- **SEANDROIDENFORCE**: Samsung appends this marker after the image. A missing marker
  only causes a warning on the splash screen; it isn't a boot blocker.

### dtb / dtbo

```bash
# dtbo.img is an Android DT table:
mkdtboimg dump dtbo.img -b dtbo/entry       # from system/libufdt/utils/src (m mkdtboimg)
for f in dtbo/entry.*; do dtc -I dtb -O dts -o "$f.dts" "$f"; done
# dtb: may be a concatenation of DTBs or a DT table
extract-dtb dtb.img -o dtb/                  # pip: extract-dtb
dtc -I dtb -O dts -o dtb/main.dts dtb/01_*.dtb
```

The decompiled DTS gives you: reserved-memory (ramoops/pstore address — chapter 10),
panel nodes and timings, touch controller, fingerprint sensor, NFC chip, the exact
`compatible` strings for kernel drivers, and the per-revision overlays (`board_rev`).

## 1.5 Partition map (Samsung PIT)

In download mode:

```bash
heimdall print-pit --no-reboot > recon/pit.txt
heimdall download-pit --output recon/a50s.pit --no-reboot
```

Each entry has `Block Count` (512-byte blocks) and `Partition Name`/`Flash Filename`.
`size_bytes = block_count * 512`. These give the `BOARD_*IMAGE_PARTITION_SIZE` values,
and `Flash Filename` gives the image name Odin expects inside a tar.

Cross-check against `/proc/partitions` (1 KiB blocks) from the live device.

## 1.6 Vendor partition: what to read

```
ven/etc/vintf/manifest.xml  (or ven/manifest.xml, ven/etc/vintf/manifest/*.xml)
    → every HAL + version the vendor provides, and target-level (FCM level)
ven/etc/vintf/compatibility_matrix.xml
    → what the vendor requires from the framework (system HALs, kernel)
ven/etc/fstab.<hardware>              → mount points, flags, encryption (fileencryption=…)
ven/etc/init/*.rc, ven/etc/init/hw/init.<hardware>.rc, init.<hardware>.usb.rc
    → every vendor service, its user/group/capabilities, class, seclabel
ven/build.prop, ven/default.prop      → vendor props (copy what matters into vendor.prop)
ven/etc/selinux/                      → vendor sepolicy; plat_sepolicy_vers.txt = vendor's policy version
ven/etc/permissions/*.xml             → hardware feature declarations
ven/etc/audio_policy_configuration.xml, mixer_paths*.xml, audio_effects.xml
ven/etc/wifi/, ven/etc/gnss/, ven/firmware/
ven/lib*/hw/*.so                      → HAL implementations (names give you platform suffixes)
ven/bin/hw/*                          → HAL service binaries
```

And from system (Samsung customisations that the vendor might depend on):

```bash
grep -rl "vendor.samsung" sys/system/etc/vintf/   # Samsung HALs declared on system side
ls sys/system/framework | grep -i samsung
```

Rule of thumb: anything the **vendor** HALs talk to on the system side (`vendor.samsung.*`
interfaces implemented in `/system`, Samsung-specific system libs that vendor
`dlopen`s) is a dependency you must replace, shim or drop.

## 1.7 Dependency graph of blobs

For any HAL you'll need to know what it pulls in:

```bash
readelf -d ven/lib64/hw/camera.exynos9611.so | grep NEEDED
# recursive:
lddtree --root ven ven/bin/hw/android.hardware.camera.provider@2.5-service_64 2>/dev/null
# which libs are NOT in vendor (=expected from system/VNDK):
for l in $(readelf -d FILE | awk '/NEEDED/{gsub(/[\[\]]/,"",$5);print $5}'); do
  [ -e ven/lib64/$l ] || echo "from system: $l"; done
```

Libraries a vendor blob expects from `/system` that are **not** in the VNDK/LL-NDK list
for your target Android are the blobs that will break — chapter 07 deals with them.

## 1.8 What you should have at the end

```
recon/
  device-info.txt  props.txt  cmdline.txt  partitions.txt  pit.txt  lshal.txt
  fw/             raw system/vendor/product images, boot/recovery unpacked, dts dumps
  notes.md        your fact sheet: header version, offsets, sizes, FCM level, VNDK,
                  HAL list, odd Samsung-isms
```
