# 06 — Device tree

Layout of a typical common + device split (Samsung Exynos):

```
device/samsung/universal9611-common/
  BoardConfigCommon.mk      arch, platform, kernel source, partitions fs types, sepolicy dirs, HAL flags
  common.mk                 PRODUCT_PACKAGES for HALs, permissions, init, overlays, props
  extract-files.{sh,py}  setup-makefiles.{sh,py}  proprietary-files.txt
  configs/                  audio, media_codecs, wifi, gps, seccomp, permissions
  rootdir/etc/              fstab.exynos9611, init.exynos9611.rc, init.exynos9611.usb.rc, ueventd.rc
  sepolicy/vendor/          *.te, file_contexts, genfs_contexts, property_contexts, hwservice_contexts, service_contexts
  overlay/  overlay-lineage/  or rro_overlays/
  manifest.xml  framework_compatibility_matrix.xml
  system.prop  vendor.prop
  lineage.dependencies
device/samsung/a50s/
  AndroidProducts.mk  lineage_a50s.mk  device.mk  BoardConfig.mk
  proprietary-files.txt  extract-files.*  setup-makefiles.*
  overlay/  (panel, brightness, UDFPS location, power_profile)
  configs/  (camera, audio amp, NFC config)
  sepolicy/ (device-only additions)
```

## 6.1 Product makefile (`lineage_a50s.mk`)

```make
$(call inherit-product, $(SRC_TARGET_DIR)/product/core_64_bit.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/full_base_telephony.mk)
$(call inherit-product, device/samsung/a50s/device.mk)
$(call inherit-product, vendor/lineage/config/common_full_phone.mk)

PRODUCT_NAME := lineage_a50s
PRODUCT_DEVICE := a50s
PRODUCT_BRAND := samsung
PRODUCT_MODEL := SM-A507F
PRODUCT_MANUFACTURER := samsung
PRODUCT_GMS_CLIENTID_BASE := android-samsung

# Stock identity (Play Integrity basic / CTS profile, Samsung apps)
PRODUCT_BUILD_PROP_OVERRIDES += \
    TARGET_PRODUCT=a50sxx \
    PRIVATE_BUILD_DESC="a50sxx-user 11 RP1A.200720.012 A507FXXU…  release-keys"
BUILD_FINGERPRINT := samsung/a50sxx/a50s:11/RP1A.200720.012/A507FXXU…:user/release-keys
```

`core_64_bit.mk` = 64-bit primary with 32-bit zygote secondary. If the stock vendor has
32-bit-only blobs (common on Exynos for audio/camera parts), you need it; don't use
`core_64_bit_only.mk`.

## 6.2 `BoardConfig.mk` — section by section

```make
# --- Arch (Exynos 9611: 4x Cortex-A73 + 4x Cortex-A53) ---
TARGET_ARCH := arm64
TARGET_ARCH_VARIANT := armv8-a
TARGET_CPU_ABI := arm64-v8a
TARGET_CPU_VARIANT := generic
TARGET_CPU_VARIANT_RUNTIME := cortex-a73
TARGET_2ND_ARCH := arm
TARGET_2ND_ARCH_VARIANT := armv8-a
TARGET_2ND_CPU_ABI := armeabi-v7a
TARGET_2ND_CPU_ABI2 := armeabi
TARGET_2ND_CPU_VARIANT := generic
TARGET_2ND_CPU_VARIANT_RUNTIME := cortex-a53

# --- Platform ---
TARGET_BOARD_PLATFORM := universal9611      # = ro.board.platform
TARGET_BOOTLOADER_BOARD_NAME := exynos9611  # = ro.product.board
TARGET_NO_BOOTLOADER := true
TARGET_NO_RADIOIMAGE := true

# --- Boot image (values from unpack_bootimg --format=mkbootimg, ch. 01.4) ---
BOARD_BOOT_HEADER_VERSION := 2
BOARD_KERNEL_BASE := 0x10000000
BOARD_KERNEL_PAGESIZE := 2048
BOARD_KERNEL_OFFSET := 0x00008000
BOARD_RAMDISK_OFFSET := 0x01000000
BOARD_KERNEL_TAGS_OFFSET := 0x00000100
BOARD_DTB_OFFSET := 0x00000000
BOARD_KERNEL_CMDLINE := androidboot.selinux=permissive          # bring-up only
BOARD_MKBOOTIMG_ARGS := --header_version $(BOARD_BOOT_HEADER_VERSION) \
    --kernel_offset $(BOARD_KERNEL_OFFSET) --ramdisk_offset $(BOARD_RAMDISK_OFFSET) \
    --tags_offset $(BOARD_KERNEL_TAGS_OFFSET) --dtb_offset $(BOARD_DTB_OFFSET) \
    --board "SRPSxxxxxxx"        # Samsung boot images carry a board string; copy stock's
# (all numeric values above are placeholders — use yours)

# --- Partitions (bytes = PIT blocks * 512) ---
BOARD_FLASH_BLOCK_SIZE := 131072
BOARD_BOOTIMAGE_PARTITION_SIZE := …
BOARD_RECOVERYIMAGE_PARTITION_SIZE := …
BOARD_DTBOIMG_PARTITION_SIZE := …
BOARD_SYSTEMIMAGE_PARTITION_SIZE := …
BOARD_VENDORIMAGE_PARTITION_SIZE := …
BOARD_CACHEIMAGE_PARTITION_SIZE := …
BOARD_SYSTEMIMAGE_FILE_SYSTEM_TYPE := ext4
BOARD_VENDORIMAGE_FILE_SYSTEM_TYPE := ext4
BOARD_CACHEIMAGE_FILE_SYSTEM_TYPE := ext4
BOARD_USERDATAIMAGE_FILE_SYSTEM_TYPE := f2fs
TARGET_COPY_OUT_VENDOR := vendor
TARGET_USERIMAGES_USE_EXT4 := true
TARGET_USERIMAGES_USE_F2FS := true
BOARD_BUILD_SYSTEM_ROOT_IMAGE := true        # launched with 9 on A-only; removed in later AOSP — see ch. 12
BOARD_ROOT_EXTRA_FOLDERS := efs omr keydata keyrefuge   # Samsung mountpoints referenced by stock fstab/rc
BOARD_ROOT_EXTRA_SYMLINKS := …

# Product/system_ext: put them inside system on devices without those partitions
TARGET_COPY_OUT_PRODUCT := system/product
TARGET_COPY_OUT_SYSTEM_EXT := system/system_ext

# --- Recovery ---
TARGET_RECOVERY_FSTAB := $(COMMON_PATH)/rootdir/etc/fstab.exynos9611
TARGET_RECOVERY_PIXEL_FORMAT := ABGR_8888
TARGET_USERIMAGES_USE_F2FS := true
BOARD_HAS_DOWNLOAD_MODE := true          # Lineage recovery: "Reboot to download mode"

# --- AVB ---
BOARD_AVB_ENABLE := false

# --- VINTF ---
DEVICE_MANIFEST_FILE := $(COMMON_PATH)/manifest.xml
DEVICE_MATRIX_FILE := $(COMMON_PATH)/compatibility_matrix.xml
DEVICE_FRAMEWORK_COMPATIBILITY_MATRIX_FILE := \
    $(COMMON_PATH)/framework_compatibility_matrix.xml \
    vendor/lineage/config/device_framework_matrix.xml
PRODUCT_OTA_ENFORCE_VINTF_KERNEL_REQUIREMENTS := false   # old kernel vs new framework kernel matrix

# --- Props ---
TARGET_SYSTEM_PROP += $(COMMON_PATH)/system.prop
TARGET_VENDOR_PROP += $(COMMON_PATH)/vendor.prop

# --- SELinux ---
BOARD_VENDOR_SEPOLICY_DIRS += $(COMMON_PATH)/sepolicy/vendor
SYSTEM_EXT_PRIVATE_SEPOLICY_DIRS += $(COMMON_PATH)/sepolicy/private
# Shared Exynos/Samsung policy shipped by LineageOS (exact include path varies per branch —
# copy the include lines from an official Exynos Samsung tree on the same branch)

# --- Hardware flags consumed by AOSP/Lineage modules ---
BOARD_HAVE_BLUETOOTH := true
BOARD_WLAN_DEVICE := slsi                   # or bcmdhd — check stock wlan driver/kernel module
WPA_SUPPLICANT_VERSION := VER_0_8_X
BOARD_WPA_SUPPLICANT_DRIVER := NL80211
BOARD_HOSTAPD_DRIVER := NL80211
WIFI_DRIVER_FW_PATH_PARAM := "/sys/module/…/parameters/firmware_path"   # from stock wifi HAL / props
TARGET_SEC_FP_HAS_FINGERPRINT_GESTURES := true   # consumed by hardware/samsung fingerprint, if applicable
```

Read every variable you copy from a sister tree: `grep -rn VAR_NAME build/ vendor/lineage/ hardware/`
shows what consumes it. If nothing consumes it on your branch, delete it.

## 6.3 `device.mk` / `common.mk`

```make
PRODUCT_SHIPPING_API_LEVEL := 28
PRODUCT_TARGET_VNDK_VERSION := 30            # pre-Android 15 branches; see ch. 12
PRODUCT_EXTRA_VNDK_VERSIONS := 30            # include VNDK-30 snapshot/APEX for the prebuilt vendor libs

# Display
TARGET_SCREEN_HEIGHT := 2340
TARGET_SCREEN_WIDTH := 1080
PRODUCT_AAPT_CONFIG := normal
PRODUCT_AAPT_PREF_CONFIG := xxhdpi

# Init / fstab / ueventd
PRODUCT_PACKAGES += fstab.exynos9611 init.exynos9611.rc init.exynos9611.usb.rc ueventd.exynos9611.rc
PRODUCT_COPY_FILES += \
    $(COMMON_PATH)/rootdir/etc/fstab.exynos9611:$(TARGET_COPY_OUT_RAMDISK)/fstab.exynos9611   # first-stage mount needs it in ramdisk/vendor_ramdisk

# HALs: prefer open-source implementations, wrap stock where needed
PRODUCT_PACKAGES += \
    android.hardware.health@2.1-service \
    android.hardware.light-service.samsung \
    android.hardware.vibrator-service.samsung \
    android.hardware.power-service.samsung-libperfmgr \
    android.hardware.biometrics.fingerprint-service.samsung \
    vendor.lineage.touch-service.samsung
# ↑ exact module names differ per branch — grep hardware/samsung for `name: "` in Android.bp

# Permissions — only what the hardware has (pm list features from stock)
PRODUCT_COPY_FILES += \
    frameworks/native/data/etc/android.hardware.fingerprint.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.fingerprint.xml \
    frameworks/native/data/etc/android.hardware.nfc.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.nfc.xml \
    …

# Overlays
DEVICE_PACKAGE_OVERLAYS += $(LOCAL_PATH)/overlay-lineage   # static overlays (old style)
PRODUCT_PACKAGES += FrameworksResA50s SystemUIResA50s       # RROs (preferred)

# Soong namespaces so hardware/samsung modules are visible
PRODUCT_SOONG_NAMESPACES += $(LOCAL_PATH) hardware/samsung hardware/samsung/aidl/power-libperfmgr
```

## 6.4 VINTF: manifest and matrices

- **Device manifest** (`manifest.xml` + fragments via `vintf_fragments` in `Android.bp`):
  declares every HAL the vendor serves. Start from the stock vendor manifest, then
  remove HALs you replace with open-source ones (and add theirs — modern AIDL HAL
  modules ship their own fragment, so only declare what isn't fragment-declared).
  `target-level` = FCM level. Must be ≥ the minimum your branch's framework still
  supports (see `hardware/interfaces/compatibility_matrices/` on your branch).
- **Device compatibility matrix**: what vendor needs from system (e.g. `vendor.lineage.*`,
  `android.frameworks.*`, Samsung's system-side HALs).
- **Framework compatibility matrix** (`DEVICE_FRAMEWORK_COMPATIBILITY_MATRIX_FILE`):
  declare the vendor-only HALs (`vendor.samsung.hardware.*`) as optional so
  `check_vintf` passes and servicemanager allows them.

Validate during build: `m check-vintf-all`, or after flashing:
`adb shell vintf` / `adb shell /system/bin/vintf` (dumps runtime VINTF and compatibility).

Runtime symptom of a missing declaration: `hwservicemanager: getTransport: Cannot find
entry … in either framework or device VINTF manifest` or `servicemanager: Could not
find … in the VINTF manifest`. The HAL starts, can't register, and its clients wait.

## 6.5 Properties

- `system.prop` → `/system/build.prop`: framework behaviour (`ro.surface_flinger.*`
  if not in vendor, `ro.config.vc_call_vol_steps`, `persist.sys.*` defaults).
- `vendor.prop` → `/vendor/build.prop`: hardware config the HALs read. Copy from stock
  `ven/build.prop`, but drop stock-only ones (`ro.security.*`, Knox, Samsung
  update/analytics props).
- Props that commonly matter on Exynos: `ro.surface_flinger.max_frame_buffer_acquired_buffers`,
  `ro.surface_flinger.vsync_event_phase_offset_ns`, `debug.sf.latch_unsignaled`,
  `ro.hardware.egl=mali`, `ro.hardware.vulkan=mali`, `ro.opengles.version=196610`,
  `ro.sf.lcd_density=420`, `ro.telephony.default_network`, `persist.vendor.radio.*`,
  `ro.vendor.multisim.simslotcount`.
- Property contexts: every new prop prefix you set needs a `property_contexts` entry
  of the right type, or `init` refuses to set it (`init: Unable to set property … : SELinux permission check failed`).

## 6.6 Overlays

Use RROs (`runtime_resource_overlay` in `Android.bp`, installed in `/vendor/overlay`)
for framework and SystemUI configs:

```bp
runtime_resource_overlay {
    name: "FrameworksResA50s",
    vendor: true,
    resource_dirs: ["res"],
    sdk_version: "current",
}
```

Typical framework `config.xml` items for a phone port:

| Resource | Source of the value |
|---|---|
| `config_screenBrightnessSettingMinimum/Maximum/Default`, `config_autoBrightnessLevels`, `config_autoBrightnessLcdBacklightValues`/`DisplayLuxLevels` | stock `framework-res.apk` (decompile with apktool) |
| `config_mainBuiltInDisplayCutout`, `config_roundedCornerRadius`, `status_bar_height_*` | stock SystemUI/framework-res; A50s has a waterdrop notch |
| `config_udfps_sensor_props` (x, y, radius) | stock `config_fod_*` / Samsung sensor props; measure if needed |
| `config_deviceHardwareKeys`, `config_lidControlsSleep`, `config_supportDoubleTapWake` | hardware |
| `config_mobile_hotspot_provision_app`, `config_tether_*` | tethering |
| `power_profile.xml` (`/vendor/etc/power_profile.xml` or overlay `xml/power_profile.xml`) | stock framework-res `xml/power_profile.xml` |
| `config_vibrator_*`, `config_defaultHapticFeedbackIntensity` | haptics |

```bash
apktool d recon/fw/sys/system/framework/framework-res.apk -o recon/framework-res
grep -n "config_screenBrightness\|config_autoBrightness" recon/framework-res/res/values/*.xml
```

## 6.7 rootdir: init and fstab

Start from stock `init.<hardware>.rc`, `init.<hardware>.usb.rc`, `ueventd.<hardware>.rc`,
`fstab.<hardware>`, then remove Samsung-only services (Knox, vaultkeeper, proca, wsm,
mobicore pieces you don't use, diagmon, hqm, CASS, etc.) **only after** confirming
nothing you need depends on them.

fstab notes:

```
# <src>                                              <mnt>   <type> <mnt_flags>                         <fs_mgr_flags>
system                                               /       ext4   ro                                  wait,first_stage_mount   # sar
/dev/block/platform/13520000.ufs/by-name/vendor     /vendor ext4   ro                                  wait,first_stage_mount
/dev/block/platform/13520000.ufs/by-name/userdata   /data   f2fs   noatime,nosuid,nodev,discard,…      latemount,wait,check,quota,reservedsize=128M,checkpoint=fs,fileencryption=aes-256-xts:aes-256-cts:v2,keydirectory=/metadata/vold/metadata_encryption
/dev/block/platform/13520000.ufs/by-name/efs         /mnt/vendor/efs ext4 …                           wait
```
(the platform path is an example — copy the one from your stock fstab / `ls -l /dev/block/by-name`)

- During bring-up **remove `fileencryption=`** (and metadata encryption) so recovery can
  read `/data` and you can write debug logs there. Add it back once keymaster/gatekeeper
  work.
- `avb`/`avb_keys` flags: drop them when AVB is disabled.
- `first_stage_mount` entries must also be reachable from first stage init — the fstab
  must be in the ramdisk (or found via DT `android,fstab` on older devices).
- `/efs` and `/sec_efs` hold IMEI/calibration: never format them, mount them read-write
  only where stock did.
