# 0. Glossary — words you will see everywhere

Learn these before anything else. Forum posts and build errors assume you know them.

| Term | Meaning |
|---|---|
| **Bootloader** | First code that runs on power-on. Locked = only signed (Samsung) images boot. Unlocked = you can boot your own. |
| **Download mode / Odin mode** | Samsung's flashing mode. You flash files from a PC with **Odin** (Windows) or **Heimdall** (Linux/macOS). Samsung phones have **no fastboot**. |
| **Recovery** | Small separate OS used to flash zips and wipe data. Stock recovery is limited; **TWRP** or **LineageOS Recovery** are custom ones. |
| **Partition** | A section of the storage: `boot`, `recovery`, `system`, `vendor`, `product`, `odm`, `userdata`, `dtbo`, `vbmeta`, … |
| **boot.img** | Kernel + ramdisk (+ sometimes device tree blob). |
| **dtb / dtbo** | Device Tree Blob / Overlay: hardware description the kernel reads at boot. |
| **vbmeta / AVB** | Android Verified Boot. Checks that images are signed. Must be **disabled** to boot custom images on Samsung. |
| **Project Treble** | Android 8+ design that splits Google's part (`/system`) from the vendor's hardware part (`/vendor`). This is what makes porting realistic. |
| **GSI** | Generic System Image — one `system.img` that runs on any Treble device using that device's own `/vendor`. |
| **VNDK** | The set of libraries `/system` and `/vendor` agree to share. `ro.vndk.version` tells you which Android version your vendor was built for. |
| **System-as-root (SAR)** | `/system` is mounted as `/`. Phones that launched with Android 9+ use it. |
| **Dynamic partitions / super** | Android 10+ phones may pack `system`, `vendor`, `product` into one `super` partition. |
| **A/B (seamless)** | Two copies of each partition (`_a`, `_b`). Most Samsungs (including A50s) are **A-only**. |
| **Device tree** (`device/<vendor>/<codename>`) | The makefiles that tell the build system about *your* phone. Not the same as the kernel's dtb! |
| **Common tree** | Device tree shared by several phones with the same chip, e.g. `device/samsung/universal9611-common`. |
| **Kernel source** (`kernel/<vendor>/<chip>`) | Linux kernel for your SoC, usually released by the OEM to comply with the GPL. |
| **Vendor blobs / proprietary files** (`vendor/<vendor>/<codename>`) | Closed-source binaries (camera, GPU, modem, fingerprint drivers) copied from stock firmware. |
| **HAL** | Hardware Abstraction Layer — the interface between Android and a hardware driver (audio HAL, camera HAL…). |
| **SELinux** | Mandatory access-control policy. "Permissive" = log violations but allow; "Enforcing" = block. Ports start permissive, finish enforcing. |
| **sepolicy** | The SELinux rules your device tree adds. |
| **Manifest (repo)** | XML list of git repositories that make up the source tree. |
| **Local manifest** | Your own extra XML (`.repo/local_manifests/*.xml`) adding device/kernel/vendor repos. |
| **lunch / breakfast / brunch** | Commands that choose what device and build type you're building. |
| **Build variant** | `user` (production), `userdebug` (production + root adb — use this), `eng` (development). |
| **Bring-up** | Getting a new device to boot for the first time. |
| **logcat / dmesg / last_kmsg** | Android log / kernel log / kernel log from the previous (crashed) boot. Your main debugging tools. |
| **Codename** | Internal device name. A50s = `a50s`, Galaxy A50 = `a50`, Exynos 9611 platform = `universal9611`. |
| **CSC / AP / BL / CP** | Parts of a Samsung firmware package: AP = system/boot/recovery, BL = bootloader, CP = modem, CSC = region config. |
