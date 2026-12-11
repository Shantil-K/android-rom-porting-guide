#
# AndroidProducts.mk — tells the build system which product makefiles exist
# and which lunch targets they offer.
#

PRODUCT_MAKEFILES := \
    $(LOCAL_DIR)/lineage_a50s.mk

# Older branches use COMMON_LUNCH_CHOICES; newer ones with release configs
# generate choices automatically. Check another tree on your branch.
COMMON_LUNCH_CHOICES := \
    lineage_a50s-userdebug \
    lineage_a50s-user \
    lineage_a50s-eng
