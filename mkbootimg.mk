# MTK boot image header support for MITO T10
#
# MT6582 bootloader expects a 512-byte MTK header in front of both the kernel
# and the ramdisk payload:
#
#   offset 0x00  magic  88 16 88 58
#   offset 0x04  u32    payload size
#   offset 0x08  char[32] "KERNEL" or "ROOTFS"
#   ...          padding to 512 bytes
#
# This is the same mechanism the stock ROM and TWRP use, so anything built
# here must keep it or the bootloader will reject the image.
#
# Requires the helper targets and INSTALLED_* variables from AOSP
# build/core/Makefile. mkbootimg.mk overrides those targets.

define make_mtk_header
  perl -e 'print pack("a4 L a32 a472", "\x88\x16\x88\x58", $$ARGV[0], $$ARGV[1], "\xFF"x472)' $(1) $(2) > $(3)
endef

$(INSTALLED_KERNEL_TARGET).mtk.header: $(INSTALLED_KERNEL_TARGET)
	size=$$($(call get-file-size,$(INSTALLED_KERNEL_TARGET))); \
		$(call make_mtk_header, $$((size)), "KERNEL", $@)

$(INSTALLED_KERNEL_TARGET).mtk: $(INSTALLED_KERNEL_TARGET).mtk.header
	$(call pretty,"Adding MTK header to kernel.")
	cat $(INSTALLED_KERNEL_TARGET).mtk.header $(INSTALLED_KERNEL_TARGET) > $@

$(INSTALLED_RAMDISK_TARGET).mtk.header: $(INSTALLED_RAMDISK_TARGET)
	size=$$($(call get-file-size,$(INSTALLED_RAMDISK_TARGET))); \
		$(call make_mtk_header, $$((size)), "ROOTFS", $@)

$(INSTALLED_RAMDISK_TARGET).mtk: $(INSTALLED_RAMDISK_TARGET).mtk.header
	$(call pretty,"Adding MTK header to ramdisk.")
	cat $(INSTALLED_RAMDISK_TARGET).mtk.header $(INSTALLED_RAMDISK_TARGET) > $@

$(PRODUCT_OUT)/recovery_kernel.mtk.header: $(recovery_kernel)
	size=$$($(call get-file-size,$(recovery_kernel))); \
		$(call make_mtk_header, $$((size)), "KERNEL", $@)

$(PRODUCT_OUT)/recovery_kernel.mtk: $(PRODUCT_OUT)/recovery_kernel.mtk.header
	cat $(PRODUCT_OUT)/recovery_kernel.mtk.header $(recovery_kernel) > $@

$(PRODUCT_OUT)/recovery_ramdisk.mtk.header: $(recovery_ramdisk)
	size=$$($(call get-file-size,$(recovery_ramdisk))); \
		$(call make_mtk_header, $$((size)), "ROOTFS", $@)

$(PRODUCT_OUT)/recovery_ramdisk.mtk: $(PRODUCT_OUT)/recovery_ramdisk.mtk.header
	cat $(PRODUCT_OUT)/recovery_ramdisk.mtk.header $(recovery_ramdisk) > $@
