# TWRP 3.4 recovery for Mito T10 — build recipe
#
# WARNING: UNTESTED. This tree has never been built or booted.
#
# This makefile inherits only what a recovery needs — no full_phone, no
# dalvik heap tuning. Keeping the product minimal is what makes a 6 MiB
# recovery partition achievable.

PRODUCT_NAME := twrp_MITOT10
PRODUCT_DEVICE := MITOT10_twrp
PRODUCT_BRAND := MITO
PRODUCT_MODEL := MITO T10
PRODUCT_MANUFACTURER := MITO

# Recovery ramdisk contents
PRODUCT_COPY_FILES += \
    device/mito/MITOT10_twrp/recovery/root/etc/twrp.fstab:recovery/root/etc/twrp.fstab \
    device/mito/MITOT10_twrp/vendor_manifest/manifest.xml:system/vendor/manifest.xml

# Keep the product tiny. Anything added here eats into the 6 MiB budget.
PRODUCT_CHARACTERISTICS := tablet

# Do not ship GApps, lineage apps or an updater in recovery.
TARGET_RECOVERY_DEVICE_MODULES := \
    libbrotli \
    libsparse \
    libext4_utils \
    libfs_mgr \
    libselinux
