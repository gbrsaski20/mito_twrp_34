#
# Device tree for Mito T10 (MT6582) — TWRP 3.4 on the android-9.0 branch
#
# WHY THIS EXISTS
# ---------------
# The TWRP 3.1.1 image that currently works on this device cannot flash any
# ROM shipped as system.new.dat.br. Its update-binary has zero brotli
# symbols, so block_image_update() aborts with E1001 -> "ERROR 7".
#
# Verified: TWRP's updater/blockimg.cpp on branch android-9.0 detects a
# ".br" suffix and decompresses through libbrotli:
#
#   blockimg.cpp:49      #include <brotli/decode.h>
#   blockimg.cpp:1608    params.nti.brotli_compressed =
#                            android::base::EndsWith(new_data_fn->data, ".br");
#   blockimg.cpp:1611    BrotliDecoderCreateInstance(...)
#   updater/Android.mk:55   libbrotli (static)
#
# Building from this tree therefore produces a recovery that can flash
# .dat.br ROMs.
#
# STATUS: WORK IN PROGRESS. This tree has never been built, let alone
# booted. See README.md.
#

LOCAL_PATH := device/mito/MITOT10_twrp

# ---------------------------------------------------------------------------
# Board
# ---------------------------------------------------------------------------
TARGET_BOARD_PLATFORM := mt6582
MTK_BOARD_PLATFORMS := mt6582

TARGET_ARCH := arm
TARGET_ARCH_VARIANT := armv7-a-neon
TARGET_ARCH_VARIANT_CPU := cortex-a7
TARGET_CPU_ABI := armeabi-v7a
TARGET_CPU_ABI2 := armeabi
TARGET_CPU_VARIANT := cortex-a7
TARGET_CPU_SMP := true
TARGET_CPU_MEMCPY_OPT_DISABLE := true
ARCH_ARM_HAVE_NEON := true
ARCH_ARM_HAVE_VFP := true

TARGET_NO_BOOTLOADER := true
TARGET_NO_RADIOIMAGE := true

# ---------------------------------------------------------------------------
# Kernel — prebuilt, XZ compressed
# ---------------------------------------------------------------------------
# Boot and recovery partitions are 6 MiB each (verified from
# MT6582_Android_scatter.txt and /proc/dumchar_info). The kernel must be XZ
# compressed or the image will not fit.
#
# Load addresses verified from the stock boot.img header:
#   kaddr 0x10008000   raddr 0x11000000   tags 0x10000100
# These differ from most MT6582 devices (LG Magna uses 0x80008000 /
# 0x84000000). Getting this wrong is exactly what broke an earlier attempt
# at porting a different recovery onto this tablet.
TARGET_PREBUILT_KERNEL := device/mito/MITOT10_twrp/prebuilt/kernel

BOARD_KERNEL_CMDLINE := androidboot.hardware=mt6582 androidboot.selinux=permissive
BOARD_KERNEL_PAGESIZE := 2048
BOARD_KERNEL_BASE := 0x10000000
BOARD_MKBOOTIMG_ARGS := \
    --kernel_offset 0x00008000 \
    --ramdisk_offset 0x01000000 \
    --second_offset 0x00f00000 \
    --tags_offset 0x00000100

# MTK bootloader requires a 512-byte header ("88 16 88 58") in front of both
# the kernel and the ramdisk. The wrapper is vendored here rather than
# borrowed from the LOS 16 tree so this repo builds on its own.
BOARD_CUSTOM_BOOTIMG_MK := device/mito/MITOT10_twrp/mkbootimg.mk

# ---------------------------------------------------------------------------
# Partitions
# ---------------------------------------------------------------------------
BOARD_BOOTIMAGE_PARTITION_SIZE := 6291456
BOARD_RECOVERYIMAGE_PARTITION_SIZE := 6291456
BOARD_SYSTEMIMAGE_PARTITION_SIZE := 1073741824
BOARD_USERDATAIMAGE_PARTITION_SIZE := 4964334592
BOARD_CACHEIMAGE_PARTITION_SIZE := 536870912
BOARD_CACHEIMAGE_FILE_SYSTEM_TYPE := ext4
BOARD_FLASH_BLOCK_SIZE := 131072

# Mito T10 DOES have a misc partition (0x2f80000, 512 KiB). Several MT6582
# peer devices (e.g. LG Magna) set this to true because they do not. Copying
# their value would break misc handling here.
BOARD_HAS_NO_MISC_PARTITION := false
BOARD_USES_MMCUTILS := true
BOARD_SUPPRESS_EMMC_WIPE := true
BOARD_SUPPRESS_SECURE_ERASE := true

# ---------------------------------------------------------------------------
# Recovery
# ---------------------------------------------------------------------------
TARGET_RECOVERY_FSTAB := device/mito/MITOT10_twrp/recovery/root/etc/twrp.fstab
TARGET_RECOVERY_PIXEL_FORMAT := "RGBA_8888"
RECOVERY_GRAPHICS_USE_LINELENGTH := true
RECOVERY_VARIANT := twrp

# The stock bootloader is unlocked and the stock ROM is 4.4.2 (API 19), far
# below android-9.0's expectations. Permissive SELinux keeps the recovery
# bootable while the policy set is still incomplete. Switch to enforcing
# only after the policy in device/mito/MITOT10_los16/sepolicy is complete.

# ---------------------------------------------------------------------------
# TWRP configuration
# ---------------------------------------------------------------------------
HAVE_SELINUX := true
RECOVERY_SDCARD_ON_DATA := true
TARGET_USERIMAGES_USE_EXT4 := true
BOARD_CHARGER_SHOW_PERCENTAGE := true

TW_THEME := landscape_mdpi
TW_MAX_BRIGHTNESS := 255
TW_DEFAULT_BRIGHTNESS := 80
TW_DEFAULT_LANGUAGE := en
TW_EXCLUDE_SUPERSU := true
TW_USE_MODEL_HARDWARE_ID_FOR_DEVICE_ID := true
TW_NO_REBOOT_BOOTLOADER := true
TW_EXCLUDE_MTP := true

# Storage paths
TW_INTERNAL_STORAGE_PATH := "/data/media"
TW_INTERNAL_STORAGE_MOUNT_POINT := "data"
TW_EXTERNAL_STORAGE_PATH := "/external_sd"
TW_EXTERNAL_STORAGE_MOUNT_POINT := "external_sd"
TW_DEFAULT_EXTERNAL_STORAGE := true

# Encryption. On a 1 GB device with a 6 MiB recovery, crypto costs both RAM
# and image size. It is off until the recovery is proven to boot; enable it
# only if you actually need to decrypt /data in recovery.
TW_INCLUDE_CRYPTO := false

# ---------------------------------------------------------------------------
# Sysfs paths
# ---------------------------------------------------------------------------
# Carried over from the TWRP 3.1.1 build that works on this device. They have
# NOT been re-verified against this kernel's sysfs layout. If brightness or
# temperature reads fail, these are the first suspects.
BACKLIGHT_PATH := "/sys/class/leds/lcd-backlight/brightness"
TW_BRIGHTNESS_PATH := /sys/class/leds/lcd-backlight/brightness
TW_CUSTOM_CPU_TEMP_PATH := /sys/devices/virtual/thermal/thermal_zone1/temp
TARGET_USE_CUSTOM_LUN_FILE_PATH := /sys/devices/platform/mt_usb/musb-hdrc.0/gadget/lun0/file
