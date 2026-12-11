#
# lineage_a50s.mk — the "product": identity of the phone + what config to inherit.
#

# 64-bit with 32-bit app support (arm64-v8a + armeabi-v7a)
$(call inherit-product, $(SRC_TARGET_DIR)/product/core_64_bit.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/full_base_telephony.mk)

# Device-specific configuration (this folder)
$(call inherit-product, device/samsung/a50s/device.mk)

# LineageOS common phone configuration.
# For another ROM, replace with that ROM's equivalent (grep its vendor/ folder).
$(call inherit-product, vendor/lineage/config/common_full_phone.mk)

# Identity — must match the folder and lunch target names
PRODUCT_NAME := lineage_a50s
PRODUCT_DEVICE := a50s
PRODUCT_BRAND := samsung
PRODUCT_MODEL := SM-A507F
PRODUCT_MANUFACTURER := samsung

PRODUCT_GMS_CLIENTID_BASE := android-samsung

# TODO: copy ro.build.fingerprint / description from your stock phone:
#   adb shell getprop ro.build.fingerprint
# BUILD_FINGERPRINT := samsung/a50sxx/a50s:11/...:user/release-keys
