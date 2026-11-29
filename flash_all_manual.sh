#!/usr/bin/env bash
# ==============================================================================
# Manual Fastboot Flasher for AAOS 17 (Baklava) on Google Pixel Tablet (tangorpro)
# ==============================================================================
set -e

# Locate ANDROID_PRODUCT_OUT automatically if not already exported
if [ -z "$ANDROID_PRODUCT_OUT" ]; then
    CURRENT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
    AOSP_ROOT="$CURRENT_DIR"
    while [ "$AOSP_ROOT" != "/" ] && [ ! -f "$AOSP_ROOT/build/envsetup.sh" ]; do
        AOSP_ROOT="$(dirname "$AOSP_ROOT")"
    done
    if [ -d "$AOSP_ROOT/out/target/product/tangorpro" ]; then
        ANDROID_PRODUCT_OUT="$AOSP_ROOT/out/target/product/tangorpro"
    elif [ -d "./out/target/product/tangorpro" ]; then
        ANDROID_PRODUCT_OUT="./out/target/product/tangorpro"
    else
        echo "[-] Error: Could not locate out/target/product/tangorpro. Set ANDROID_PRODUCT_OUT first."
        exit 1
    fi
fi

echo "Using images from: $ANDROID_PRODUCT_OUT"
if [ -z "$(fastboot devices 2>/dev/null)" ]; then
    echo "Waiting for device in bootloader..."
    while [ -z "$(fastboot devices 2>/dev/null)" ]; do
        sleep 1
    done
fi

echo "Setting active slot to 'a' (matching super.img logical partition layout)..."
fastboot set_active a

echo "Flashing boot, kernel, firmware, and dynamic super partitions..."
fastboot flash boot "$ANDROID_PRODUCT_OUT/boot.img"
fastboot flash init_boot "$ANDROID_PRODUCT_OUT/init_boot.img"
fastboot flash dtbo "$ANDROID_PRODUCT_OUT/dtbo.img"
fastboot flash pvmfw "$ANDROID_PRODUCT_OUT/pvmfw.img"
fastboot flash vendor_boot "$ANDROID_PRODUCT_OUT/vendor_boot.img"
fastboot flash vendor_kernel_boot "$ANDROID_PRODUCT_OUT/vendor_kernel_boot.img"
fastboot flash --disable-verity --disable-verification vbmeta "$ANDROID_PRODUCT_OUT/vbmeta.img"
fastboot flash --disable-verity --disable-verification vbmeta_system "$ANDROID_PRODUCT_OUT/vbmeta_system.img"
fastboot flash --disable-verity --disable-verification vbmeta_vendor "$ANDROID_PRODUCT_OUT/vbmeta_vendor.img"
fastboot flash super "$ANDROID_PRODUCT_OUT/super.img"

echo "Wiping userdata and rebooting..."
fastboot -w reboot
echo "Flashing complete!"
