#
# BoardConfig.mk skeleton — every TODO is explained in docs/06-device-tree.md (6.2),
# with the source of each value in docs/01-recon-and-firmware.md.
#

DEVICE_PATH := device/samsung/a50s

# ---------- Architecture (adb shell getprop ro.product.cpu.abilist) ----------
TARGET_ARCH := arm64
TARGET_ARCH_VARIANT := armv8-2a
TARGET_CPU_ABI := arm64-v8a
TARGET_CPU_VARIANT := cortex-a73     # TODO: check SoC spec (9611: 4x A73 + 4x A53)

TARGET_2ND_ARCH := arm
TARGET_2ND_ARCH_VARIANT := armv8-2a
TARGET_2ND_CPU_ABI := armeabi-v7a
TARGET_2ND_CPU_ABI2 := armeabi
TARGET_2ND_CPU_VARIANT := cortex-a53

# ---------- Platform ----------
TARGET_BOARD_PLATFORM := universal9611  # TODO: adb shell getprop ro.board.platform
TARGET_BOOTLOADER_BOARD_NAME := exynos9611
TARGET_NO_BOOTLOADER := true
TARGET_NO_RADIOIMAGE := true

# ---------- Kernel ----------
# Header version / offsets: read them from your STOCK boot.img with
#   unpack_bootimg --boot_img boot.img      (from AOSP system/tools/mkbootimg)
BOARD_BOOT_HEADER_VERSION := 1             # TODO
BOARD_KERNEL_BASE := 0x10000000            # TODO
BOARD_KERNEL_PAGESIZE := 2048              # TODO
BOARD_KERNEL_CMDLINE := androidboot.selinux=permissive   # permissive only for bring-up!
BOARD_MKBOOTIMG_ARGS := --header_version $(BOARD_BOOT_HEADER_VERSION)
BOARD_KERNEL_IMAGE_NAME := Image

TARGET_KERNEL_SOURCE := kernel/samsung/universal9611
TARGET_KERNEL_CONFIG := exynos9611-a50sxx_defconfig   # TODO: from Samsung's README_Kernel.txt
# First boot alternative — use stock kernel:
# TARGET_PREBUILT_KERNEL := $(DEVICE_PATH)/prebuilt/Image

# ---------- Partitions (bytes) ----------
# TODO: get real sizes:  adb shell su -c "cat /proc/partitions"  (1 KiB blocks × 1024)
BOARD_BOOTIMAGE_PARTITION_SIZE := 0       # TODO
BOARD_RECOVERYIMAGE_PARTITION_SIZE := 0   # TODO
BOARD_SYSTEMIMAGE_PARTITION_SIZE := 0     # TODO
BOARD_VENDORIMAGE_PARTITION_SIZE := 0     # TODO
BOARD_FLASH_BLOCK_SIZE := 262144

BOARD_SYSTEMIMAGE_FILE_SYSTEM_TYPE := ext4
BOARD_VENDORIMAGE_FILE_SYSTEM_TYPE := ext4
BOARD_USERDATAIMAGE_FILE_SYSTEM_TYPE := f2fs   # TODO: check stock fstab
TARGET_COPY_OUT_VENDOR := vendor

BOARD_BUILD_SYSTEM_ROOT_IMAGE := true      # launched with Android 9 → system-as-root
# A-only device: no AB_OTA_UPDATER

# ---------- Recovery ----------
TARGET_RECOVERY_FSTAB := $(DEVICE_PATH)/rootdir/etc/fstab.exynos9611
TARGET_RECOVERY_PIXEL_FORMAT := "ABGR_8888"

# ---------- Verified boot ----------
# Samsung bootloader ignores custom AVB keys; most trees disable AVB for system builds.
BOARD_AVB_ENABLE := false

# ---------- Treble / VINTF ----------
DEVICE_MANIFEST_FILE := $(DEVICE_PATH)/manifest.xml
BOARD_VNDK_VERSION := current      # removed on Android 15+ branches — see docs/12-uprev.md

# ---------- SELinux ----------
BOARD_VENDOR_SEPOLICY_DIRS += $(DEVICE_PATH)/sepolicy/vendor

# Bring-up only! Remove once all blobs are in place.
# ALLOW_MISSING_DEPENDENCIES := true
