# Android Automotive OS 17 (Baklava) on Google Pixel Tablet (`tangorpro`)

[![Release](https://img.shields.io/github/v/release/a17-tangorpro-aaos/manifest?color=blue&label=Release&style=flat-square)](https://github.com/a17-tangorpro-aaos/manifest/releases/tag/v17.0-baklava-v1.0)
[![Target](https://img.shields.io/badge/Device-Pixel%20Tablet%20%28tangorpro%29-informational?style=flat-square)](https://developers.google.com/android/images#tangorpro)
[![SoC](https://img.shields.io/badge/SoC-Google%20Tensor%20G2-blueviolet?style=flat-square)](https://store.google.com)
[![AOSP](https://img.shields.io/badge/AOSP-17.0%20%28Baklava%29-orange?style=flat-square)](https://android.googlesource.com)
[![Kernel](https://img.shields.io/badge/Kernel-6.1%20LTS-success?style=flat-square)](https://android.googlesource.com/device/google/tangorpro-kernels/6.1)
[![License](https://img.shields.io/badge/License-Apache%202.0-lightgrey?style=flat-square)](LICENSE)

This repository provides the manifest and complete build instructions to compile and run **Android Automotive OS 17 (Baklava)** natively on the **Google Pixel Tablet (`tangorpro`)**.

---

### Quick Navigation
[**Prebuilt Flashing**](#flashing-prebuilt-images) • 
[**Source Code Setup**](#source-code-setup) • 
[**Repository Reference**](#repository-structure--modifications) • 
[**Technical Architecture**](#technical-architecture) • 
[**Building from Source**](#compilation-and-flashing) • 
[**BootControl HAL Injection**](#2-injecting-the-bootcontrol-hal-into-vendorimg-required) • 
[**Subsystem Status**](#subsystem-status) • 
[**Recovery & Fastboot**](#recovery--diagnostics) • 
[**Revert to Stock**](#reverting-to-stock-android-15)

---

## Requirements

### Host Environment
* **Operating System:** Ubuntu 22.04 LTS or 24.04 LTS (x86_64)
* **CPU:** 16+ physical cores recommended
* **RAM:** 32 GB minimum (configure at least 32 GB swap if building with 32 GB RAM)
* **Storage:** 400 GB free space on NVMe storage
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

## Flashing Prebuilt Images

Tested prebuilt images are available on GitHub Releases:
* **Release:** [AAOS 17 Baklava Release v1.0](https://github.com/a17-tangorpro-aaos/manifest/releases/tag/v17.0-baklava-v1.0)
* **Archive:** `aaos17_pixel_tablet_tangorpro_v1.0.zip` (1.39 GB)

### Method A: Automated Flashing (Recommended)
Put the tablet into Fastboot mode by holding **Power + Volume Down** from a powered-off state. Extract the archive and execute the flash script:

```bash
# Linux / macOS:
chmod +x flash-all.sh
./flash-all.sh

# Windows:
flash-all.bat
```

> [!TIP]
> The automated script verifies device unlock status, flashes partitions with `--disable-verity --disable-verification`, writes `super.img`, formats userdata, reboots, and configures landscape orientation and touch handling over ADB.

### Method B: Manual Fastboot Flashing
Standalone release archives bundle dynamic partitions into `super.img` (populated in slot `a`) rather than supplying uncompressed images. Switch active slot to `a` and flash partitions explicitly:

```bash
fastboot set_active a
fastboot flash boot boot.img
fastboot flash init_boot init_boot.img
fastboot flash vendor_boot vendor_boot.img
fastboot flash vendor_kernel_boot vendor_kernel_boot.img
fastboot flash dtbo dtbo.img
fastboot flash pvmfw pvmfw.img
fastboot flash --disable-verity --disable-verification vbmeta vbmeta.img
fastboot flash --disable-verity --disable-verification vbmeta_system vbmeta_system.img
fastboot flash --disable-verity --disable-verification vbmeta_vendor vbmeta_vendor.img
fastboot flash super super.img
fastboot -w reboot
```

### First-Boot Provisioning
Initial boot takes approximately 60–90 seconds while runtime caches initialize. Once the device boots into Android, run these ADB commands to configure display rotation and disable rotary controller touch interception:

```bash
adb wait-for-device

# Force physical landscape display orientation (270 degrees)
adb shell settings put system accelerometer_rotation 0
adb shell settings put system user_rotation 3

# Disable rotary controller to prevent touch focus locks on capacitive screens
adb shell pm disable-user --user 0 com.android.car.rotary
adb shell pm disable-user --user 10 com.android.car.rotary

# Disable stub home launcher and show Car Launcher
adb shell pm disable-user --user 10 com.android.car.stub.launcher
adb shell am start -a android.intent.action.MAIN -c android.intent.category.HOME
```

**Why these packages are disabled on Pixel Tablet:**
* **`com.android.car.rotary` (`CarRotaryController`):** An AAOS accessibility service designed for cars with a physical rotary dial / jog knob. Because the Pixel Tablet is a pure capacitive touchscreen device with no rotary hardware, leaving it enabled attaches an on-screen rotary overlay window that intercepts accessibility focus events and can freeze or block touchscreen taps. It is disabled for both `User 0` (Headless System User) and `User 10` (Driver).
* **`com.android.car.stub.launcher` (`StubHome`):** A blank placeholder launcher included in AOSP 17 Automotive (`DEWD`) targets for multi-display task-stack windowing (`AutoTaskStackWindowing`). Because its `HOME` intent filter has `priority=20` while `CarLauncher` has `priority=0`, Android picks `StubHome` first and displays a blank black screen on single-screen tablets unless disabled. *(Note: If you switch to a newly created Guest or secondary user profile, run the same `pm disable-user --user <ID>` commands for that user ID—or remove `/system/priv-app/StubCarLauncher` via `adb remount`—to prevent a blank screen on new profiles.)*

---

## Source Code Setup

### 1. Initialize and Sync Workspace
```bash
mkdir -p ~/aaos_on_pixel
cd ~/aaos_on_pixel

repo init -u https://github.com/a17-tangorpro-aaos/manifest -b android-17.0.0_r1-tangorpro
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

The manifest replaces upstream repositories with adapted forks from [`a17-tangorpro-aaos`](https://github.com/a17-tangorpro-aaos):

| Repository | Path in Source Tree | Branch | Description & Key Changes |
| :--- | :--- | :--- | :--- |
| [`manifest`](https://github.com/a17-tangorpro-aaos/manifest) | `manifest/` | `android-17.0.0_r1-tangorpro` | Custom manifest chaining upstream AOSP with tangorpro forks. |
| [`packages_apps_Car_Settings`](https://github.com/a17-tangorpro-aaos/packages_apps_Car_Settings) | `packages/apps/Car/Settings` | `android-17.0.0_r1-tangorpro` | Automotive settings adapted for tablet screens and audio routing guard. |
| [`packages_services_Car`](https://github.com/a17-tangorpro-aaos/packages_services_Car) | `packages/services/Car` | `android-17.0.0_r1-tangorpro` | `CarUpdatableDewdRRO` overlay (single task stack, default `CarLauncher`). |
| [`bootable_recovery`](https://github.com/a17-tangorpro-aaos/bootable_recovery) | `bootable/recovery` | `android-17.0.0_r1-tangorpro` | Set `vendor_available: true` on `libbootloader_message_vendor` for BootControl linking. |
| [`device_google_car`](https://github.com/a17-tangorpro-aaos/device_google_car) | `device/google_car` | `android-17.0.0_r1-tangorpro` | Clean automotive base product definitions (removed proprietary GMS ties, added `disable_secretkeeper.rc` & `sepolicy_system_ext`). |
| [`hardware_interfaces`](https://github.com/a17-tangorpro-aaos/hardware_interfaces) | `hardware/interfaces` | `android-17.0.0_r1-tangorpro` | Relocated Vehicle HAL (VHAL V4) & AudioControl HAL (V6) to `system_ext`. |
| [`build_release`](https://github.com/a17-tangorpro-aaos/build_release) | `build/release` | `android-17.0.0_r1-tangorpro` | Pinned `RELEASE_KERNEL_TANGORPRO_VERSION` from `6.12` to `6.1` for Android 17 trunk staging. |
| [`build_soong`](https://github.com/a17-tangorpro-aaos/build_soong) | `build/soong` | `android-17.0.0_r1-tangorpro` | Allowlisted Tensor graphics & `gchips` `Android.mk` files in `androidmk_denylist.go`. |
| [`external_skia`](https://github.com/a17-tangorpro-aaos/external_skia) | `external/skia` | `android-17.0.0_r1-tangorpro` | Skia 2D graphics rendering build configuration for A17. |
| [`system_core`](https://github.com/a17-tangorpro-aaos/system_core) | `system/core` | `android-17.0.0_r1-tangorpro` | Updated deprecated `rust_static_std` defaults in `debuggerd`. |
| [`system_extras`](https://github.com/a17-tangorpro-aaos/system_extras) | `system/extras` | `android-17.0.0_r1-tangorpro` | Fixed Rust linking dependencies in `simpleperf`. |
| [`system_unwinding`](https://github.com/a17-tangorpro-aaos/system_unwinding) | `system/unwinding` | `android-17.0.0_r1-tangorpro` | Fixed Rust linking dependencies in `libunwindstack`. |
| [`device_google_tangorpro`](https://github.com/a17-tangorpro-aaos/device_google_tangorpro) | `device/google/tangorpro` | `android-17.0.0_r1-tangorpro` | Kernel 6.1 paths, `panic=0`, RescueParty disabled, `SettingsProvider` landscape defaults, `inject_bootcontrol_hal.sh`. |
| [`device_google_gs201`](https://github.com/a17-tangorpro-aaos/device_google_gs201) | `device/google/gs201` | `android-17.0.0_r1-tangorpro` | Tensor G2 C++20/libc++ compatibility fixes (`powerstats`, `UsbDataSessionMonitor.h`). |
| [`device_google_gs-common`](https://github.com/a17-tangorpro-aaos/device_google_gs-common) | `device/google/gs-common` | `android-17.0.0_r1-tangorpro` | Patched BootControl HAL (AIDL & HIDL) for slot safety (anti-EDL lockout). |
| [`device_google_gs201-sepolicy`](https://github.com/a17-tangorpro-aaos/device_google_gs201-sepolicy) | `device/google/gs201-sepolicy` | `android-17.0.0_r1-tangorpro` | SELinux policies for automotive services in `system_ext`. |
| [`device_google_gs101`](https://github.com/a17-tangorpro-aaos/device_google_gs101) | `device/google/gs101` | `android-17.0.0_r1-tangorpro` | Tensor base definitions and display compositor interfaces. |
| [`hardware_google_pixel`](https://github.com/a17-tangorpro-aaos/hardware_google_pixel) | `hardware/google/pixel` | `android-17.0.0_r1-tangorpro` | Pixel hardware abstraction interfaces. |
| [`hardware_google_graphics_common`](https://github.com/a17-tangorpro-aaos/hardware_google_graphics_common) | `hardware/google/graphics/common` | `android-17.0.0_r1-tangorpro` | Buffer allocation and common graphics interfaces. |
| [`hardware_google_graphics_gs101`](https://github.com/a17-tangorpro-aaos/hardware_google_graphics_gs101) | `hardware/google/graphics/gs101` | `android-17.0.0_r1-tangorpro` | Exynos HWC compositor (`libhwc2.1`) enabling 60fps hardware acceleration. |
| [`hardware_google_graphics_gs201`](https://github.com/a17-tangorpro-aaos/hardware_google_graphics_gs201) | `hardware/google/graphics/gs201` | `android-17.0.0_r1-tangorpro` | Gralloc and hardware composer bindings for Tensor G2. |

---

## Technical Architecture

```text
+-------------------------------------------------------------------------+
|                       Android Automotive Framework                      |
|           (CarService, CarAudioService, CarLauncher, SystemUI)          |
+------------------------------------+------------------------------------+
                                     |
                   +-----------------+-----------------+
                   |                                   |
                   v (Late Mount)                      v (Early Init)
+------------------------------------+   +--------------------------------+
|            system_ext              |   |             vendor             |
| ---------------------------------- |   | ------------------------------ |
| • Vehicle HAL (VHAL) [AIDL]        |   | • BootControl HAL [AIDL]       |
| • AudioControl HAL [AIDL]          |   |   (class early_hal)            |
| • Framework-level Automotive HALs  |   | • Stock Proprietary Binaries   |
| • type="framework" in VINTF        |   | • Untouched SELinux Policy     |
+------------------------------------+   +--------------------------------+
```

### 1. BootControl HAL Slot Safety & Prebuilt Vendor Injection
The Pixel bootloader (ABL) records boot attempt counts in `devinfo`. If an unhandled crash or freeze occurs across consecutive boots, ABL decrements `retry_count`. When both slots reach `retry_count = 0`, the device enters Exynos emergency download (EDL) mode (`18d1:4f00`).

To ensure safe recovery during development, `device/google/gs-common/bootctrl/aidl/BootControl.cpp` patches the constructor to reset both slots on every boot:
```cpp
// Patched in BootControl::BootControl():
reset_boot_slots_to_safe_defaults(); // sets unbootable=0, retry_count=3, successful=1
```

#### Why BootControl Requires Vendor Injection vs. system_ext Relocation
A common question in Treble bring-up is: *Why inject BootControl into `vendor.img` while relocating other automotive HALs to `system_ext`?*

1. **Early Boot Execution Timing (`class early_hal`):**  
   BootControl is invoked by `init` during early initialization (`class early_hal`) before dynamic partitions like `/system_ext` are mounted. Moving BootControl to `/system_ext` would cause `init` to fail before storage partitions can be mounted.
2. **Pre-existing Vendor VINTF & Init Definition:**  
   Google's prebuilt `vendor.img` already defines `/vendor/bin/hw/android.hardware.boot-service.default-pixel` in its init `.rc` files and `/vendor/etc/vintf/manifest.xml`. Replacing the binary directly in `vendor.img` preserves the existing vendor VINTF contract and SELinux domain without requiring vendor policy changes.

Because Google's driver package provides `vendor.img` as an existing filesystem (`vendor/google_devices/tangorpro/proprietary/vendor.img`), running `m superimage` packages Google's stock vendor image rather than the newly built binary from `out/target/product/tangorpro/vendor/bin/hw/`. See [**Injecting the BootControl HAL into `vendor.img`**](#2-injecting-the-bootcontrol-hal-into-vendorimg-required) below for the exact post-build injection commands (automated script and manual `debugfs` steps).

### 2. Hardware Compositing (libhwc2.1)
Default automotive generic builds fall back to software rendering (`swiftshader`), limiting UI frame rates to 5–10 fps. We adapted `hardware/google/graphics/gs101` to compile `libhwc2.1`, linking directly with Mali GPU and Exynos Display Processor (DPU) drivers for full 60fps hardware-accelerated rendering.

### 3. Touch Digitizer Mapping (.idc)
Consumer tablets report touch events differently than fixed automotive in-dash head units. We added `device/google/tangorpro/NVTCapacitiveTouchScreen.idc`:
```properties
touch.deviceType = touchScreen
touch.orientationAware = 1
```
This aligns touch coordinates and USI active stylus tracking with the 2560x1600 physical display in landscape orientation.

### 4. Automotive Treble HALs in system_ext (Framework HAL Architecture)
Standard automotive platforms host the Vehicle HAL (VHAL) and AudioControl HAL in `/vendor`. However, on consumer hardware like the Pixel Tablet:
1. **No Existing Vendor Definitions:** The stock vendor image contains no automotive VINTF entries, init scripts, or automotive SELinux type definitions.
2. **Treble Integrity:** Modifying the prebuilt vendor partition's compiled SELinux policy (`vendor_sepolicy.cil`) and VINTF manifests is fragile and breaks Treble isolation.

Following official Android Treble design for platform extensions (the same pattern used by Automotive GSI and Cuttlefish), automotive domain HALs are hosted in `system_ext` as **Framework HALs**:
- **Vehicle HAL (VHAL):** Built as `android.hardware.automotive.vehicle@V4-default-service` in `system_ext` (`system_ext_specific: true`) with `type="framework"` in its VINTF manifest.
- **AudioControl HAL:** Relocated to `system_ext` with dynamic multizone routing enabled.

This cleanly separates device-specific hardware drivers (which remain untouched in the vendor partition) from automotive domain logic (managed in the framework-extensible `system_ext` partition).

### 5. Automotive Windowing & Car Launcher
In `packages/services/Car/car_product/dewd/rro/CarUpdatableDewdRRO/res/values/config.xml`:
- `config_isUsingAutoTaskStackWindowing` is set to `false`. Multi-display vehicle window managers expect external instrument clusters and crash on single-panel tablets.
- `config_driverHomeComponent` is set to `com.android.car.carlauncher/.CarLauncher`.

### 6. Crash Loop Protection
`panic=0` is added to `BOARD_KERNEL_CMDLINE` in `device/google/tangorpro/tangorpro/BoardConfig.mk`. If an unhandled kernel panic occurs during driver bring-up, the system freezes safely instead of repeatedly rebooting and exhausting bootloader retry counts.

---

## Compilation and Flashing

### 1. Build from Source
After running `repo sync` and extracting Google's proprietary drivers (`extract-google_devices-tangorpro.sh`), compile the Automotive OS target:
```bash
cd ~/aaos_on_pixel
source build/envsetup.sh
lunch aosp_tangorpro_car-trunk_staging-userdebug

# Compile the complete AOSP tree
m -j$(nproc)
```

### 2. Injecting the BootControl HAL into `vendor.img` (Required)
> [!IMPORTANT]
> Google's proprietary driver archive installs a **prebuilt** `vendor.img` at `vendor/google_devices/tangorpro/proprietary/vendor.img`. Because `vendor.img` is prebuilt, running `m -j$(nproc)` compiles our safety-patched BootControl HAL (`android.hardware.boot-service.default-pixel`) into `out/target/product/tangorpro/vendor/bin/hw/`, **but does not automatically package it into `vendor.img` or `super.img`**.
>
> You must inject the compiled binary into `vendor.img` and regenerate `super.img` before flashing, otherwise the tablet will boot with Google's stock BootControl HAL and will not reset A/B slot retry counters automatically.

#### Option A: Automated Injection Script (Recommended)
Run the helper script synced by this manifest (`device/google/tangorpro/inject_bootcontrol_hal.sh`, also available in `.repo/manifests/inject_bootcontrol_hal.sh`):
```bash
./device/google/tangorpro/inject_bootcontrol_hal.sh
```
This script verifies `debugfs`, builds `android.hardware.boot-service.default-pixel` if needed, injects it into both `vendor/google_devices/tangorpro/proprietary/vendor.img` and `out/target/product/tangorpro/vendor.img` with the exact mode/UID/GID/SELinux xattr, and runs `m superimage -j$(nproc)`.

#### Option B: Manual `debugfs` Injection Commands
If you prefer to execute each step manually after `m -j$(nproc)`:
```bash
# 1. Build the patched BootControl HAL binary (if not already built)
m android.hardware.boot-service.default-pixel -j$(nproc)

# 2. Inject into Google's extracted prebuilt vendor.img with exact permissions & SELinux label
VENDOR_IMG="vendor/google_devices/tangorpro/proprietary/vendor.img"
debugfs -w "$VENDOR_IMG" << 'EOF'
rm /bin/hw/android.hardware.boot-service.default-pixel
write out/target/product/tangorpro/vendor/bin/hw/android.hardware.boot-service.default-pixel /bin/hw/android.hardware.boot-service.default-pixel
sif /bin/hw/android.hardware.boot-service.default-pixel mode 0100755
sif /bin/hw/android.hardware.boot-service.default-pixel uid 0
sif /bin/hw/android.hardware.boot-service.default-pixel gid 2000
ea_set /bin/hw/android.hardware.boot-service.default-pixel security.selinux u:object_r:hal_bootctl_default_exec:s0
EOF

# 3. Apply the same injection to the staged out/ vendor.img (if present)
if [ -f "out/target/product/tangorpro/vendor.img" ]; then
debugfs -w out/target/product/tangorpro/vendor.img << 'EOF'
rm /bin/hw/android.hardware.boot-service.default-pixel
write out/target/product/tangorpro/vendor/bin/hw/android.hardware.boot-service.default-pixel /bin/hw/android.hardware.boot-service.default-pixel
sif /bin/hw/android.hardware.boot-service.default-pixel mode 0100755
sif /bin/hw/android.hardware.boot-service.default-pixel uid 0
sif /bin/hw/android.hardware.boot-service.default-pixel gid 2000
ea_set /bin/hw/android.hardware.boot-service.default-pixel security.selinux u:object_r:hal_bootctl_default_exec:s0
EOF
fi

# 4. Repack super.img with the patched vendor.img
m superimage -j$(nproc)
```

#### Verify the Injection (Post-Boot)
After flashing and booting, confirm that the safety-patched HAL executed:
```bash
# 1. Check kernel log via ADB
adb shell dmesg | grep bootcontrolhal
# Expected: bootcontrolhal: BootControl safety patch (AIDL): forcing slots to be bootable and successful

# 2. Check slot retry counters in Fastboot
adb reboot bootloader
fastboot getvar all 2>&1 | grep -E "slot-retry-count|slot-successful"
# Expected: slot-retry-count:a:3, slot-retry-count:b:3, slot-successful:a:yes, slot-successful:b:yes
```

### 3. Flashing the Source Build

#### Option A: Automated Script
Use the [`flash_all_manual.sh`](flash_all_manual.sh) helper script (synced to `.repo/manifests/flash_all_manual.sh`):
```bash
./.repo/manifests/flash_all_manual.sh
```

#### Option B: Fastboot Command Line
```bash
adb reboot bootloader
ANDROID_PRODUCT_OUT=out/target/product/tangorpro fastboot flashall -w --disable-verity --disable-verification
```

---

## Subsystem Status

| Subsystem | Status | Technical Details |
| :--- | :---: | :--- |
| **Graphics & Display** | `🟢 Operational` | 60fps hardware-accelerated rendering via `libhwc2.1` Exynos HWC. |
| **Touchscreen & Stylus** | `🟢 Operational` | Landscape digitizer coordinate mapping via `NVTCapacitiveTouchScreen.idc`. |
| **Wi-Fi (802.11ax)** | `🟢 Operational` | Functional via Tensor G2 Wi-Fi HAL. |
| **Bluetooth 5.2** | `🟢 Operational` | Functional for audio streaming and input devices. |
| **Audio Routing** | `🟢 Operational` | Multizone `CarAudioService` with Dynamic Audio Routing. |
| **Vehicle HAL (VHAL)** | `🟢 Operational` | AIDL Mock VHAL running in `system_ext` with `CarSettings` support. |
| **Boot & Slot Safety** | `🟢 Operational` | BootControl HAL slot safety (`retry_count = 3`, `successful = 1`). |

---

## Recovery & Diagnostics

### Fastboot `getvar` & Boot Slot Inspection
First boot into Fastboot mode (either via `adb reboot bootloader` or by holding **Power + Volume Down** while powered off):

```bash
# Reboot into Fastboot from Android
adb reboot bootloader

# Print all bootloader variables
fastboot getvar all

# Filter for A/B slot state, retry counts, and unbootable flags
# (Note: fastboot writes output to stderr, so 2>&1 is required when piping to grep)
fastboot getvar all 2>&1 | grep -E "current-slot|slot-retry-count|slot-successful|slot-unbootable"

# Query individual variables directly
fastboot getvar current-slot
fastboot getvar unlocked
fastboot getvar version-bootloader
```

### Manual Slot Switching & Reboot
If you need to manually switch the active A/B boot slot in Fastboot:
```bash
# Set slot A active (or 'b')
fastboot set_active a

# Boot back into Android
fastboot reboot
```

---

## Reverting to Stock Android 15

To return the Pixel Tablet from AAOS 17 back to standard consumer Android 15, use either Google's web-based Android Flash Tool or the official factory image package.

### Option A: Android Flash Tool (Web Browser)
The Android Flash Tool runs directly in Chromium-based browsers (Chrome, Brave, Chromium) using WebUSB.

1. Connect the tablet to your PC and boot into Fastboot mode (**Power + Volume Down**).
2. Open [flash.android.com](https://flash.android.com) in your browser.
3. Select **Add new device** and choose the Pixel Tablet (`tangorpro`).
4. Select the target build: **Android 15.0.0 (`BP1A.250505.005`)** or the latest stable release.
5. In the flash configuration, enable **Wipe Device** and **Force Flash All Partitions**.
6. Click **Install build** and keep the device connected until the process completes.

### Option B: Fastboot Factory Image Package
1. Download the official factory image for the Pixel Tablet (`tangorpro`):
   - [Google Pixel Factory Images](https://developers.google.com/android/images#tangorpro)
   - Target build: `BP1A.250505.005` (or newer).
2. Extract the archive:
   ```bash
   unzip tangorpro-bp1a.250505.005-factory-*.zip
   cd tangorpro-bp1a.250505.005
   ```
3. Put the device into Fastboot mode and run the factory flasher:
   ```bash
   # Linux / macOS:
   ./flash-all.sh

   # Windows:
   flash-all.bat
   ```
   This reflashes all stock factory partitions, restores stock AVB metadata signatures, and formats `userdata`.

> [!CAUTION]
> **Warning regarding Bootloader Locking:**  
> Do not attempt to re-lock the bootloader (`fastboot flashing lock`) while custom partitions or disabled AVB verification flags are active. Only re-lock the bootloader after stock factory images have been flashed and the device has completed a full, successful boot into stock Android.
