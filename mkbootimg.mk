# Copyright (C) 2026 The LineageOS Project
# SPDX-License-Identifier: Apache-2.0

# Boot and recovery images for the Samsung bootloader: AOSP mkbootimg (header
# version 0), then the separate DTBH device tree and SEANDROIDENFORCE added by
# mkbootimg_dt.py. This replaces hardware/samsung/mkbootimg.mk and
# mkbootimg --dt, which LineageOS 24 dropped.

MKBOOTIMG_DT := $(dir $(BOARD_CUSTOM_BOOTIMG_MK))mkbootimg_dt.py

# dt.img, built from the kernel's dtbs. vendor/lineage/build/tasks/dt_image.mk
# leaves this to devices that set BOARD_CUSTOM_BOOTIMG_MK.
INSTALLED_DTIMAGE_TARGET := $(PRODUCT_OUT)/dt.img
DTBTOOL := $(HOST_OUT_EXECUTABLES)/$(TARGET_CUSTOM_DTBTOOL)$(HOST_EXECUTABLE_SUFFIX)
# The most specific directory that exists wins. Recursive: KERNEL_OUT is set
# later, by vendor/lineage/build/tasks/kernel.mk.
MKBOOTIMG_DTB_DIRS = $(addprefix $(KERNEL_OUT)/arch/$(KERNEL_ARCH)/boot/,dts/exynos/ dts/ ./)

$(INSTALLED_DTIMAGE_TARGET): $(DTBTOOL) $(INSTALLED_KERNEL_TARGET)
	$(call pretty,"Target dt image: $@")
	$(hide) for dir in $(MKBOOTIMG_DTB_DIRS); do \
	    if [ -d "$$dir" ]; then dtb_dir="$$dir"; break; fi; \
	done; \
	$(DTBTOOL) $(BOARD_DTBTOOL_ARGS) -o $@ -s $(BOARD_KERNEL_PAGESIZE) -p $(KERNEL_OUT)/scripts/dtc/ "$$dtb_dir"
	$(hide) chmod a+r $@

.PHONY: dtimage
dtimage: $(INSTALLED_DTIMAGE_TARGET)

$(INSTALLED_BOOTIMAGE_TARGET): $(MKBOOTIMG) $(INTERNAL_BOOTIMAGE_FILES) $(INSTALLED_KERNEL_TARGET) \
		$(INSTALLED_DTIMAGE_TARGET) $(MKBOOTIMG_DT)
	$(call pretty,"Target boot image: $@")
	$(hide) $(MKBOOTIMG) --kernel $(call bootimage-to-kernel,$@) $(INTERNAL_BOOTIMAGE_ARGS) \
	    $(INTERNAL_MKBOOTIMG_VERSION_ARGS) $(BOARD_MKBOOTIMG_ARGS) --output $@
	$(hide) python3 $(MKBOOTIMG_DT) $@ $(INSTALLED_DTIMAGE_TARGET)
	$(hide) $(call assert-max-image-size,$@,$(BOARD_BOOTIMAGE_PARTITION_SIZE),raw)
	@echo "Made boot image: $@"

$(INSTALLED_RECOVERYIMAGE_TARGET): $(recoveryimage-deps) $(INSTALLED_DTIMAGE_TARGET) $(MKBOOTIMG_DT)
	@echo "----- Making recovery image ------"
	$(hide) $(MKBOOTIMG) $(INTERNAL_RECOVERYIMAGE_ARGS) $(INTERNAL_MKBOOTIMG_VERSION_ARGS) \
	    $(BOARD_MKBOOTIMG_ARGS) --output $@
	$(hide) python3 $(MKBOOTIMG_DT) $@ $(INSTALLED_DTIMAGE_TARGET)
	$(hide) $(call assert-max-image-size,$@,$(BOARD_RECOVERYIMAGE_PARTITION_SIZE),raw)
	@echo "Made recovery image: $@"

# Keep recovery small enough for the bootloader while boot uses gzip. Make passes
# target-specific variables on to prerequisites, and recovery depends on the boot
# ramdisk, so pin that one to gzip.
$(INSTALLED_RAMDISK_TARGET): COMPRESSION_COMMAND := $(GZIP)
$(INSTALLED_RAMDISK_TARGET): $(GZIP)
$(recovery_ramdisk): COMPRESSION_COMMAND := $(XZ) -f -c --check=crc32 --lzma2=dict=32MiB
$(recovery_ramdisk): $(XZ)
