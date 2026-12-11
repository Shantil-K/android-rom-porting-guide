# 2. Know your device

Before porting you must answer these questions. All answers come **from the phone itself**
or from the firmware — never guess.

## 2.1 Enable adb

Settings → About phone → Software information → tap **Build number** 7 times →
Developer options → enable **USB debugging**. Connect the phone and run:

```bash
adb devices          # accept the prompt on the phone
```

## 2.2 Collect the facts

Run `scripts/device-info.sh` from this repo, or by hand:

```bash
adb shell getprop ro.product.model            # e.g. SM-A507F
adb shell getprop ro.product.device           # codename, e.g. a50s
adb shell getprop ro.board.platform           # SoC platform
adb shell getprop ro.hardware                 # e.g. exynos9611
adb shell getprop ro.product.cpu.abi          # arm64-v8a → you want arm64 builds
adb shell getprop ro.build.version.release    # current Android version
adb shell getprop ro.product.first_api_level  # Android version it LAUNCHED with
adb shell getprop ro.treble.enabled           # true → GSIs and Treble porting possible
adb shell getprop ro.vndk.version             # vendor's Android API level
adb shell getprop ro.build.system_root_image  # true → system-as-root
adb shell getprop ro.boot.dynamic_partitions  # true → uses super partition
adb shell getprop ro.boot.slot_suffix         # non-empty → A/B device
adb shell ls -l /dev/block/by-name/           # list of partitions (may need root)
adb shell cat /proc/version                   # kernel version
```

## 2.3 What the answers mean

| Fact | Why it matters |
|---|---|
| Codename | The name of your device tree, lunch target and output folder. |
| SoC / platform | Find **other phones with the same chip** — their trees are your best starting point. |
| Treble = true | Porting is mostly "make system talk to the existing vendor". Without Treble, you're in for much more work. |
| VNDK version | Which Android version your vendor blobs expect. Newer ROMs on old vendor need shims/patches. |
| A/B, SAR, dynamic | Decide the `BoardConfig.mk` partition settings and which GSI type to use. |
| Kernel version | Newer Android versions need certain kernel features (e.g. eBPF on 4.9+/4.14+). |

## 2.4 Find existing work (do not start from zero)

Search, in this order:

1. **LineageOS wiki** — is your device or a sibling officially supported? https://wiki.lineageos.org/devices
2. **GitHub** — search `device_<vendor>_<codename>` (e.g. `device_samsung_a50s`),
   `android_device_samsung_a50s`, and the common tree for your chip
   (e.g. `universal9611`, `exynos9611`).
3. **XDA forums** — your device's section. Look for ROMs whose posts link to sources.
4. **Sister devices** — phones with the same SoC (for Exynos 9611: Galaxy A50s, M21, M31,
   M31s, A51, F41, Tab S6 Lite…). A tree for any of them is a huge head start.

Write down: which tree, which branch (Android version), when it was last updated,
and who maintains it.

## 2.5 Get the stock firmware and kernel source

- Firmware: download the full firmware for your **exact model and CSC region** (see the
  A50s example for tools). Keep it forever — it is your undo button.
- Kernel source: https://opensource.samsung.com → search your model number → download
  the archive matching your firmware version.
