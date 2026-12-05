# Android Automotive OS 17 r2 (`CP4A.261205.010`) on Google Pixel Tablet (`tangorpro`)

[![Branch](https://img.shields.io/badge/Branch-android--17.0.0__r2--tangorpro-blue?style=flat-square)](https://github.com/a17-tangorpro-aaos/manifest/tree/android-17.0.0_r2-tangorpro)
[![Release](https://img.shields.io/badge/Release-v17.0.0__r2--cp4a-brightgreen?style=flat-square)](https://github.com/a17-tangorpro-aaos/manifest/releases/latest)
[![Target](https://img.shields.io/badge/Device-Pixel%20Tablet%20%28tangorpro%29-informational?style=flat-square)](https://developers.google.com/android/images#tangorpro)
[![SoC](https://img.shields.io/badge/SoC-Google%20Tensor%20G2-blueviolet?style=flat-square)](https://store.google.com)
[![AOSP](https://img.shields.io/badge/AOSP-17.0.0__r2%20%28SDK%2037.2%20%7C%20CP4A%29-orange?style=flat-square)](https://android.googlesource.com/platform/manifest/+/refs/tags/android-17.0.0_r2)
[![Kernel](https://img.shields.io/badge/Kernel-6.1%20LTS-success?style=flat-square)](https://android.googlesource.com/device/google/tangorpro-kernels/6.1)
[![License](https://img.shields.io/badge/License-Apache%202.0-lightgrey?style=flat-square)](https://www.apache.org/licenses/LICENSE-2.0)

This repository provides the manifest, prebuilt 1-click flashable images, and complete build instructions to compile and run **Android Automotive OS 17 r2** (`android-17.0.0_r2` / `CP4A.261205.010` / SDK `37.2` `CINNAMON_BUN_2`, security patch `2026-12-05`) natively on the **Google Pixel Tablet (`tangorpro`)**.

> [!TIP]
> **Want to flash without building from source?** Download the prebuilt 1-click flashable zip (`aaos17_r2_pixel_tablet_tangorpro_cp4a.zip` with `flash-all.sh` / `flash-all.bat` and embedded BootControl slot safety) from the [**Latest GitHub Release (`v17.0.0_r2-cp4a`)**](https://github.com/a17-tangorpro-aaos/manifest/releases/latest).

---

### Quick Navigation
[**What's New in This r2 Port**](#whats-new-in-this-r2-port) •
[**Requirements**](#requirements) •
[**Source Code Setup**](#source-code-setup) •
[**Repository Reference**](#repository-structure--modifications) •
[**Technical Architecture**](#technical-architecture) •
[**Building from Source**](#compilation-and-flashing) •
[**Subsystem Status**](#subsystem-status) •
[**Revert to Stock**](#reverting-to-stock-android-15)

---

## What's New in This `r2` Port

### Upstream AOSP `android-17.0.0_r2` Base (Google)
Upgraded from `android-17.0.0_r1` (`CP2A.260605.016`, SDK `37.0`) to **`android-17.0.0_r2`** (`CP4A.261205.010`, SDK `37.2`, SPL `2026-12-05` — **Android 17 QPR2 / AAOS 26Q4**), targeting the `cp4a` (`aosp_current`) release config with **JDK 25**, **DEX v41**, **D8 release mode by default**, and **Clang `r596125`**.

> For Google's full list of platform and automotive changes between `r1` and `r2`, see the official release notes:
> [Android Automotive 26Q4 (AAOS 17 QPR2)](https://source.android.com/docs/automotive/start/releases/aaos-26q4) • [Android 17 / QPR1 / QPR2 Platform Release Notes](https://source.android.com/docs/whatsnew/android-17-release)

### Pixel Tablet (`tangorpro`) Port Changes & Fixes Applied for `r2`
The items below are **our device-porting changes and fixes** to bring up `android-17.0.0_r2` cleanly on Pixel Tablet hardware:

* **Leaner Fork Footprint (7 `r1` Forks Dropped → Clean Upstream AOSP):**
  * `packages/services/Car`: Dropped completely! Native Android 17 r2 **Landscape ScalableUI / DEWD** (`CarReferenceDynamicRRO` + `StubCarLauncher` + `CarUpdatableDewdRRO`) runs straight from untouched upstream AOSP — eliminating the last squashed fork so **100% (15/15)** of custom repos preserve full upstream git history.
  * `packages/apps/Car/Settings`: Upstream r2 fixed `AudioRouteController.getDefaultAvailabilityStatus()` and moved `CarSettings` to `/system_ext` with AppFunctions V2.
  * `build/release`: Eliminated by pinning `TARGET_LINUX_KERNEL_VERSION := 6.1` directly in `device/google/tangorpro/device-tangorpro.mk`.
  * `external/skia`, `system/core`, `system/extras`, `system/unwinding`: All build cleanly from untouched upstream `android-17.0.0_r2`.
* **Porting Fixes Applied for `r2` Bring-Up (2 New Forks):**
  * **`hardware_google_gchips` (new fork):** Replaced root-of-source-tree `include_dirs: ["."]` with `local_include_dirs: ["."]` in `gralloc4/interfaces/libs/drmutils/Android.bp` to satisfy r2 Soong's ban on whole-tree globs.
  * **`packages_apps_Car_LatinIME` (new fork):** Fixed an upstream `android-17.0.0_r2` regression (`def5c7ec02be`) in `KeyboardView.onBufferDraw()` where replacing `canvas.clipRect(mDirtyRect, Op.REPLACE)` with `canvas.clipRect(mDirtyRect)` without `canvas.save()`/`canvas.restore()` permanently collapsed `mCanvas`'s clip rect to empty, freezing the keyboard visually when switching between QWERTY and `123#` numbers/symbols.
  * **`hardware_google_graphics_common`:** Updated `hwc3/Android.mk` to `android.hardware.graphics.composer3-command-buffer-V5` after r2 split `composer3-command-buffer` into versioned header libraries.
  * **`device_google_gs201` & `device_google_gs101`:** Migrated `UsbDataSessionMonitor.cpp` from removed flag `enable_report_usb_data_compliance_warning` to `enable_usb_data_compliance_warning`.
  * **`device_google_car`:** Rebased onto r2's upstream `tangorpro_car` updates (`aaudio.mmap_policy=1`, `persist.sys.tap_gesture=0`, GPS toggle); enables native Android 17 r2 **Landscape ScalableUI / DEWD** (`maindynamic` via `car_dewd_landscape_common.mk`), installs `/product/usr/idc/*.idc` (`ORIENTATION_270`) for 1:1 touch/stylus alignment, defaults `config_defaultNightMode=2`, and overrides prebuilt Android 15 `vendor.img` display props in `/product/etc/build.prop` (`ro.sf.lcd_density=220`, `ro.surface_flinger.primary_display_orientation=ORIENTATION_270`).
  * **`hardware_interfaces`:** Relocates Vehicle HAL (`@V4`) and AudioControl HAL to `system_ext`, migrating AudioControl (`android.hardware.audiocontrol.internal_system`) to r2's `system_android_*` audio AIDL defaults and `libaudio_aidl_conversion_common_ndk_system`.
  * **`build_soong` manifest fix:** Added `<linkfile>` entries for `Android.bp` and `bootstrap.bash` so fresh clones bootstrap cleanly.

---

## Requirements

### Host Environment
* **Operating System:** Ubuntu 20.04 / 22.04 / 24.04 LTS (x86_64)
* **CPU:** 16+ physical cores recommended
* **RAM:** 32 GB minimum (configure at least 32 GB swap if building with 32 GB RAM)
* **Storage:** 450 GB free space on NVMe storage
* **Packages:**
  ```bash
  sudo apt update
  sudo apt install -y git-core gnupg flex bison build-essential zip curl zlib1g-dev \
      libc6-dev-i386 x11proto-core-dev libx11-dev lib32z1-dev libgl1-mesa-dev \
      libxml2-utils xsltproc unzip fontconfig python3 python3-pip \
      android-sdk-platform-tools-common e2fsprogs f2fs-tools
  ```
* **Repo tool:** Google's `repo` binary installed in `$PATH`.

### Target Device
* Google Pixel Tablet (`tangorpro`)
* Unlocked bootloader (`fastboot flashing unlock`)
* Baseline factory firmware: Android 15.0.0 (**`BP1A.250505.005`**)
* High-quality USB-C cable connected directly to a rear motherboard port (avoid USB hubs)

---

## Source Code Setup

### 1. Initialize and Sync Workspace
```bash
mkdir -p ~/aaos_on_pixel
cd ~/aaos_on_pixel

repo init -u https://github.com/a17-tangorpro-aaos/manifest -b android-17.0.0_r2-tangorpro
repo sync -c -j$(nproc)
```

### 2. Extract Proprietary Vendor Binaries
The Pixel Tablet requires Tensor G2 drivers from Google:
* **Build ID:** Android 15.0.0 (`BP1A.250505.005`)
* **Download Link:** [Google Drivers for Pixel Devices](https://developers.google.com/android/drivers#tangorpro)

Extract the archive at the root of the AOSP workspace and run the extraction script:
```bash
tar -xvf google_devices-tangorpro-bp1a.250505.005-*.tgz
./extract-google_devices-tangorpro.sh
```
Accept the license agreement. This populates `vendor/google_devices/tangorpro/`.

---

## Repository Structure & Modifications

The manifest chains upstream `refs/tags/android-17.0.0_r2` (1,089 projects) with adapted forks from [`a17-tangorpro-aaos`](https://github.com/a17-tangorpro-aaos) on branch **`android-17.0.0_r2-tangorpro`**:

| Repository | Path in Source Tree | Branch | Description & Key Changes |
| :--- | :--- | :--- | :--- |
| [`manifest`](https://github.com/a17-tangorpro-aaos/manifest) | `.repo/manifests` | `android-17.0.0_r2-tangorpro` | Custom manifest chaining upstream `android-17.0.0_r2.xml` with tangorpro forks. |
| [`packages_apps_Car_LatinIME`](https://github.com/a17-tangorpro-aaos/packages_apps_Car_LatinIME) | `packages/apps/Car/LatinIME` | `android-17.0.0_r2-tangorpro` | **New in r2:** Wraps `KeyboardView.onBufferDraw()` in `canvas.save()`/`canvas.restore()` so `123#` ↔ `ABC` layout switching renders properly. |
| [`device_google_car`](https://github.com/a17-tangorpro-aaos/device_google_car) | `device/google_car` | `android-17.0.0_r2-tangorpro` | Rebased on r2 `tangorpro_car`; `system_ext` VHAL/AudioControl packaging, native Landscape ScalableUI/DEWD (`maindynamic`), `/product/usr/idc/*.idc`, `220 dpi`, `ORIENTATION_270`, and `config_defaultNightMode=2`. |
| [`hardware_interfaces`](https://github.com/a17-tangorpro-aaos/hardware_interfaces) | `hardware/interfaces` | `android-17.0.0_r2-tangorpro` | Rebased on r2; relocates Vehicle HAL (`@V4`) & AudioControl HAL to `system_ext` (`type="framework"`). |
| [`build_soong`](https://github.com/a17-tangorpro-aaos/build_soong) | `build/soong` | `android-17.0.0_r2-tangorpro` | Rebased on r2; allowlists legacy Tensor/Pixel graphics `Android.mk` files in `androidmk_denylist.go`. |
| [`device_google_tangorpro`](https://github.com/a17-tangorpro-aaos/device_google_tangorpro) | `device/google/tangorpro` | `android-17.0.0_r2-tangorpro` | Device tree, pinned `TARGET_LINUX_KERNEL_VERSION := 6.1`, and `inject_bootcontrol_hal.sh` (`cp4a`). |
| [`device_google_gs201`](https://github.com/a17-tangorpro-aaos/device_google_gs201) | `device/google/gs201` | `android-17.0.0_r2-tangorpro` | Tensor G2 platform definitions, `panic=0`, and r2 USB compliance warning flag update. |
| [`device_google_gs-common`](https://github.com/a17-tangorpro-aaos/device_google_gs-common) | `device/google/gs-common` | `android-17.0.0_r2-tangorpro` | Patched BootControl HAL (AIDL & HIDL) for slot safety (anti-EDL lockout). |
| [`device_google_gs201-sepolicy`](https://github.com/a17-tangorpro-aaos/device_google_gs201-sepolicy) | `device/google/gs201-sepolicy` | `android-17.0.0_r2-tangorpro` | SELinux policies adapted for Android 17 compatibility. |
| [`device_google_gs101`](https://github.com/a17-tangorpro-aaos/device_google_gs101) | `device/google/gs101` | `android-17.0.0_r2-tangorpro` | Tensor shared references and r2 USB compliance warning flag update. |
| [`hardware_google_pixel`](https://github.com/a17-tangorpro-aaos/hardware_google_pixel) | `hardware/google/pixel` | `android-17.0.0_r2-tangorpro` | Pixel Health, Power, PowerStats, and Thermal HAL compatibility for Android 17. |
| [`hardware_google_gchips`](https://github.com/a17-tangorpro-aaos/hardware_google_gchips) | `hardware/google/gchips` | `android-17.0.0_r2-tangorpro` | **New in r2:** Replaces forbidden `include_dirs: ["."]` with `local_include_dirs: ["."]` in `gralloc4/interfaces/libs/drmutils/Android.bp`. |
| [`hardware_google_graphics_common`](https://github.com/a17-tangorpro-aaos/hardware_google_graphics_common) | `hardware/google/graphics/common` | `android-17.0.0_r2-tangorpro` | HWC3 / `libhwc2.1` bindings updated to `android.hardware.graphics.composer3-command-buffer-V5` for r2. |
| [`hardware_google_graphics_gs101`](https://github.com/a17-tangorpro-aaos/hardware_google_graphics_gs101) | `hardware/google/graphics/gs101` | `android-17.0.0_r2-tangorpro` | Exynos HWC compositor (`libhwc2.1`) enabling 60fps hardware acceleration. |
| [`hardware_google_graphics_gs201`](https://github.com/a17-tangorpro-aaos/hardware_google_graphics_gs201) | `hardware/google/graphics/gs201` | `android-17.0.0_r2-tangorpro` | Gralloc and hardware composer bindings for Tensor G2. |

> [!NOTE]
> **Git History Policy:** **100% (15 of 15)** of the repositories above preserve full upstream AOSP commit history (`android-17.0.0_r2` for AOSP forks, `24Q3` / `android-15.0.0_r1` for Pixel/Tensor trees) with zero squashed repositories.

### Upgrading an Existing `r1` Workspace
Switch the manifest branch and re-sync:
```bash
repo init -b android-17.0.0_r2-tangorpro
repo sync -c --force-sync -j$(nproc)
```
The 7 dropped `r1` forks (`packages/services/Car`, `packages/apps/Car/Settings`, `build/release`, `external/skia`, `system/core`, `system/extras`, `system/unwinding`) automatically return to clean upstream `android-17.0.0_r2`.

---

## Technical Architecture

```text
+-------------------------------------------------------------------------+
|                       Android Automotive Framework                      |
|         (CarService, CarAudioService, ScalableUI/DEWD, SystemUI)        |
+------------------------------------+------------------------------------+
                                     |
                   +-----------------+-----------------+
                   |                                   |
                   v (Late Mount)                      v (Early Init)
+------------------------------------+   +--------------------------------+
|            system_ext              |   |             vendor             |
| ---------------------------------- |   | ------------------------------ |
| • Vehicle HAL (VHAL) [AIDL V4]     |   | • BootControl HAL [AIDL]       |
| • AudioControl HAL [AIDL V6]       |   |   (class early_hal)            |
| • CarSettings (upstream r2)        |   | • Stock Proprietary Binaries   |
| • Framework-level Automotive HALs  |   | • Untouched SELinux Policy     |
| • type="framework" in VINTF        |   |                                |
+------------------------------------+   +--------------------------------+
```

### 1. BootControl HAL Slot Safety & Prebuilt Vendor Injection
The Pixel bootloader (ABL) records boot attempt counts in `devinfo`. If an unhandled crash or freeze occurs across consecutive boots, ABL decrements `retry_count`. When both slots reach `retry_count = 0`, the device enters Exynos emergency download (EDL) mode (`18d1:4f00`).

To ensure safe recovery during development, `device/google/gs-common/bootctrl/aidl/BootControl.cpp` patches the constructor to reset both slots on every boot:
```cpp
// Patched in BootControl::BootControl():
reset_boot_slots_to_safe_defaults(); // sets unbootable=0, retry_count=3, successful=1
```

#### Why BootControl Requires Vendor Injection vs. `system_ext` Relocation
1. **Early Boot Execution Timing (`class early_hal`):**
   BootControl is invoked by `init` during early initialization (`class early_hal`) before dynamic partitions like `/system_ext` are mounted.
2. **Pre-existing Vendor VINTF & Init Definition:**
   Google's prebuilt `vendor.img` already defines `/vendor/bin/hw/android.hardware.boot-service.default-pixel` in its init `.rc` files and `/vendor/etc/vintf/manifest.xml`. Replacing the binary directly in `vendor.img` preserves the existing vendor VINTF contract and SELinux domain without requiring vendor policy changes.

#### Automated BootControl Injection
Run the bundled `inject_bootcontrol_hal.sh` script (from `.repo/manifests/inject_bootcontrol_hal.sh` or `device/google/tangorpro/inject_bootcontrol_hal.sh`) to compile the patched BootControl HAL, inject it into `vendor.img` with proper permissions and NUL-terminated SELinux context, and rebuild `super.img`:
```bash
./device/google/tangorpro/inject_bootcontrol_hal.sh
```

<details>
<summary><b>Manual debugfs injection steps (Alternative)</b></summary>

```bash
# 1. Build the BootControl HAL binary
m android.hardware.boot-service.default-pixel -j$(nproc)

# 2. Inject into vendor.img (note: use `cd /bin/hw` + `-f` command file + NUL-terminated SELinux xattr)
TARGET_HAL="$PWD/out/target/product/tangorpro/vendor/bin/hw/android.hardware.boot-service.default-pixel"
VENDOR_IMG="$PWD/vendor/google_devices/tangorpro/proprietary/vendor.img"
CMDFILE="$(mktemp)"
cat > "$CMDFILE" << EOF
cd /bin/hw
rm android.hardware.boot-service.default-pixel
write $TARGET_HAL android.hardware.boot-service.default-pixel
sif android.hardware.boot-service.default-pixel mode 0100755
sif android.hardware.boot-service.default-pixel uid 0
sif android.hardware.boot-service.default-pixel gid 2000
ea_set android.hardware.boot-service.default-pixel security.selinux "u:object_r:hal_bootctl_default_exec:s0\000"
EOF
debugfs -w -f "$CMDFILE" "$VENDOR_IMG"
rm -f "$CMDFILE"

# 3. Verify mode (0755), uid/gid (0:2000), and NUL-terminated security.selinux xattr (39 bytes)
debugfs -R "stat /bin/hw/android.hardware.boot-service.default-pixel" "$VENDOR_IMG"

# 4. Pack the final dynamic super partition
m superimage -j$(nproc)
```
</details>

**Verification:**
After booting, check kernel log:
```bash
adb shell dmesg | grep bootcontrolhal
# Expected: bootcontrolhal: BootControl safety patch (AIDL): forcing slots to be bootable and successful
```
In fastboot mode, verify that retry counters are preserved:
```bash
fastboot getvar all 2>&1 | grep -E "slot-retry-count|slot-successful"
# Expected: slot-retry-count:a:3, slot-retry-count:b:3, slot-successful:a:yes, slot-successful:b:yes
```

### 2. Hardware Compositing (`libhwc2.1` & HWC3)
`hardware/google/graphics/common` and `hardware/google/graphics/gs101` compile `libhwc2.1` and HWC3 (using `android.hardware.graphics.composer3-command-buffer-V5` for r2) linking with Mali GPU and Exynos Display Processor (DPU) drivers for 60fps hardware-accelerated rendering.

### 3. Touch Digitizer & Stylus Mapping (`.idc`)
`device/google_car/tangorpro_car/{NVTCapacitiveTouchScreen,NVTCapacitivePen,USI_Stylus}.idc` (`touch.orientation = ORIENTATION_270`) are installed to `/product/usr/idc/` (which `InputDevice.cpp` loads before `/vendor/usr/idc/`), overriding the stock Android 15 `vendor.img`'s `ORIENTATION_0` configs for 1:1 touch and USI stylus alignment on the `2560x1600` landscape display (`220 dpi`).

### 4. Automotive Treble HALs in `system_ext` (Framework HAL Architecture)
Following official Android Treble design for platform extensions:
- **Vehicle HAL (VHAL):** Built as `android.hardware.automotive.vehicle@V4-default-service` in `system_ext` (`system_ext_specific: true`) with `type="framework"` in its VINTF manifest.
- **AudioControl HAL:** Relocated to `system_ext` with dynamic multizone routing enabled.

### 5. Android 17 ScalableUI / DEWD & Native Display Scaling
In `device/google_car/tangorpro_car/aosp_tangorpro_car.mk`:
- Inherits upstream `packages/services/Car/car_product/dewd/car_dewd_landscape_common.mk` with `ro.boot.car.dewd.config=maindynamic` (`CarReferenceDynamicRRO` + `CarSystemUIDewdUIRRO` + `CarUpdatableDewdRRO` + `StubCarLauncher`), delivering Android 17 r2's native **Landscape ScalableUI / DEWD** experience (floating status pills, widget panel with `+` widget picker, edge-to-edge map panel, scalable rounded app panels, and bottom HVAC/dock bar).
- `PRODUCT_PRODUCT_PROPERTIES` sets `ro.sf.lcd_density=220` and `ro.surface_flinger.primary_display_orientation=ORIENTATION_270` in `/product/etc/build.prop` (which takes precedence over the prebuilt Android 15 `vendor.img`'s `320` dpi / `ORIENTATION_0`), giving native `2560x1600` landscape boot at `220 dpi`.

### 6. Crash Loop Protection
`panic=0` is added to `BOARD_KERNEL_CMDLINE` in `device/google/gs201/BoardConfig.mk` to prevent uncontrolled crash loops from exhausting bootloader slot retry counters.

---

## Compilation and Flashing

### 1. Build from Source
```bash
cd ~/aaos_on_pixel
source build/envsetup.sh
lunch aosp_tangorpro_car-cp4a-userdebug

# 1. Compile the complete tree (produces BUILD_ID=CP4A.261205.010, SDK 37.2)
m -j$(nproc)

# 2. Inject BootControl HAL into vendor.img and rebuild super.img
./device/google/tangorpro/inject_bootcontrol_hal.sh
```

### 2. Flashing the Source Build

Put the Pixel Tablet into Fastboot mode (**Power + Volume Down** from powered-off state):

#### Option A: Fastboot `flashall`
```bash
adb reboot bootloader
ANDROID_PRODUCT_OUT=out/target/product/tangorpro fastboot flashall -w --disable-verity --disable-verification
```

#### Option B: Explicit Partition Flashing
```bash
OUT=out/target/product/tangorpro
fastboot flash boot "$OUT/boot.img"
fastboot flash init_boot "$OUT/init_boot.img"
fastboot flash vendor_boot "$OUT/vendor_boot.img"
fastboot flash vendor_kernel_boot "$OUT/vendor_kernel_boot.img"
fastboot flash dtbo "$OUT/dtbo.img"
fastboot flash pvmfw "$OUT/pvmfw.img"
fastboot flash --disable-verity --disable-verification vbmeta "$OUT/vbmeta.img"
fastboot flash --disable-verity --disable-verification vbmeta_system "$OUT/vbmeta_system.img"
fastboot flash --disable-verity --disable-verification vbmeta_vendor "$OUT/vbmeta_vendor.img"
fastboot flash super "$OUT/super.img"
fastboot -w reboot
```

### 3. First-Boot Provisioning (Optional)
Initial boot takes approximately 60–90 seconds while runtime caches initialize. Landscape orientation (`2560x1600` @ `220 dpi`), touch mapping, and Landscape ScalableUI / DEWD (`maindynamic`) activate automatically on boot. To persist AAOS Dark Mode across reboots (overriding VHAL's default `NIGHT_MODE=false`) and disable rotary focus locks on capacitive screens:

```bash
adb wait-for-device

# Persist AAOS Dark Mode (overrides VHAL default NIGHT_MODE=false)
adb shell settings put global android.car.FORCED_DAY_NIGHT_MODE 2

# Optional: Disable rotary controller to prevent touch focus locks on capacitive screens
adb shell pm disable-user --user 0 com.android.car.rotary
adb shell pm disable-user --user 10 com.android.car.rotary
```

---

## Subsystem Status

| Subsystem | Status | Technical Details |
| :--- | :---: | :--- |
| **Graphics & Display** | `🟢 Operational` | 60fps hardware-accelerated rendering via `libhwc2.1` & HWC3 (`composer3-command-buffer-V5`), native `2560x1600` landscape at `220 dpi`. |
| **Touchscreen & Stylus** | `🟢 Operational` | 1:1 landscape digitizer & USI stylus mapping via `/product/usr/idc/{NVTCapacitiveTouchScreen,NVTCapacitivePen,USI_Stylus}.idc`. |
| **On-Screen Keyboard** | `🟢 Operational` | `CarLatinIME` with `KeyboardView` `Canvas` save/restore fix (QWERTY ↔ `123#` numbers/symbols switching verified). |
| **Wi-Fi (802.11ax)** | `🟢 Operational` | Functional via Tensor G2 Wi-Fi HAL. |
| **Bluetooth 5.2** | `🟢 Operational` | Functional for audio streaming and input devices (BT LE Audio allowlist bypassed in r2). |
| **Audio Routing** | `🟢 Operational` | Multizone `CarAudioService` with Dynamic Audio Routing (`aaudio.mmap_policy=1`). |
| **Vehicle HAL (VHAL)** | `🟢 Operational` | AIDL V4 Mock VHAL running in `system_ext` with upstream r2 `CarSettings` in `system_ext`. |
| **Boot & Slot Safety** | `🟢 Operational` | BootControl HAL slot safety (`retry_count = 3`, `successful = 1`). |

---

## Recovery & Diagnostics

### Fastboot Slot Inspection and Manual Recovery
```bash
# Query active slot and retry counts
fastboot getvar all 2>&1 | grep -E "current-slot|slot-retry-count|slot-successful"

# Set slot A active and reboot
fastboot set_active a
fastboot reboot
```

---

## Reverting to Stock Android 15

To return the Pixel Tablet from AAOS 17 back to standard consumer Android 15, use either Google's web-based Android Flash Tool ([flash.android.com](https://flash.android.com)) or the official factory image package (`BP1A.250505.005` or newer) from [Google Pixel Factory Images](https://developers.google.com/android/images#tangorpro):

```bash
unzip tangorpro-bp1a.250505.005-factory-*.zip
cd tangorpro-bp1a.250505.005
./flash-all.sh
```

> [!CAUTION]
> **Warning regarding Bootloader Locking:**
> Do not attempt to re-lock the bootloader (`fastboot flashing lock`) while custom partitions or disabled AVB verification flags are active. Only re-lock the bootloader after stock factory images have been flashed and the device has completed a full, successful boot into stock Android.
