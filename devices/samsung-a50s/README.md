# Samsung Galaxy A50s — bring-up notes

> Verify everything here against your own unit with `scripts/device-info.sh` and your
> firmware dump. Region variants (SM-A507F / FN / A5070) differ in NFC and modem.

## Facts

| | |
|---|---|
| Models | SM-A507F, SM-A507FN, SM-A5070 |
| Codename / board | `a50s` / `universal9611` (Exynos 9611: 4×A73 @2.3 GHz + 4×A53, Mali-G72 MP3) |
| Display | 6.4" Super AMOLED 1080×2340, waterdrop notch, under-display optical fingerprint |
| Launch / last stock | Android 9 (One UI 1.5) / Android 11 (One UI 3.1) |
| Ship API / VNDK | 28 / 30 (on Android 11 firmware) |
| Kernel | 4.14.x |
| Layout | A-only, system-as-root, no `super` (confirm with `ro.boot.dynamic_partitions` and PIT) |
| Flashing | Odin / Heimdall, no fastboot |

## Existing work to start from

Exynos 9611 has an active community covering A51, M21, M31, M31s, F41, M30s, M21s and
Tab S6 Lite: unified kernels (e.g. the Exynos9611Development org on GitHub), common
device trees, recovery trees, and LineageOS builds posted in their XDA threads and
Telegram groups. The A50 (Exynos 9610, `a50`) also has LineageOS trees.

Before writing anything:

1. Search GitHub for `device_samsung_a50s`, `universal9611-common`,
   `exynos9611-common`, `kernel_samsung_universal9611`, `proprietary_vendor_samsung_a50s`.
2. Open the XDA A50s and A51/M31 forums, find ROM threads with linked sources, and note
   the branch and last commit date of each tree.
3. Pick the most recently maintained `universal9611-common` and a sister device tree
   on the same branch as your base (ch. 03 strategy, situation "port from sister").

## Device-specific delta vs. sister devices (to verify)

| Area | A50s specifics to check |
|---|---|
| Panel | AMOLED panel driver + DTS node, brightness range, HBM path |
| Touch | Touch IC driver and `/sys/class/sec/tsp` commands (FOD/AOD) |
| Fingerprint | Optical UDFPS (sensor vendor via stock blobs/dmesg); coordinates for `config_udfps_sensor_props` |
| Cameras | 48 MP main + 8 MP ultra-wide + 5 MP depth, 32 MP front — sensor names from `dmesg`/camera blobs differ from A51/M31 |
| NFC | Present on some variants only; chip type from kernel/stock config |
| Battery | 4000 mAh; health HAL values, `power_profile.xml` from stock |
| Audio amp | Check `ven/firmware` / dmesg for amp |
| Partition sizes | From your PIT — do not copy sister values |

## Bring-up checklist

- [ ] Stock firmware (BL/AP/CP/CSC) archived, build number + bootloader bit noted
- [ ] `efs`/`sec_efs` backed up from TWRP, copied off-device
- [ ] `recon/` complete (ch. 01): props, PIT, boot image params, dtb/dtbo DTS, vendor manifest, fstab, rc files
- [ ] GSI tested, works-matrix baseline recorded (ch. 03 level 1)
- [ ] Kernel builds standalone from source, boots with stock ramdisk
- [ ] Samsung security options off, pstore/last_kmsg verified after a forced panic
- [ ] Device tree from sister, renamed, partition sizes and boot params replaced with A50s values
- [ ] Level 2: system-only build on stock vendor reaches boot_completed
- [ ] Blobs list built from A50s dump, pinned; level 3 full vendor build boots
- [ ] Subsystems (ch. 11) one by one; works-matrix filled
- [ ] SELinux enforcing, encryption on, release keys (ch. 13)
- [ ] Kernel + trees published
