# Porting LineageOS / AOSP-based ROMs to unsupported devices

A detailed, practical guide to bringing up an AOSP-based ROM (LineageOS used as the
reference) on a device without official support: from dissecting the stock firmware
to building the kernel, writing the device tree, fixing up proprietary blobs, writing
sepolicy, debugging the first boots, bringing up each subsystem, moving to newer
Android versions on an old vendor, and signing releases.

The running example is the **Samsung Galaxy A50s (SM-A507F, `a50s`, Exynos 9611 /
`universal9611`, launched on Android 9, last stock Android 11)**. Everything Samsung-
or Exynos-specific is marked as such; the method is the same for any Treble device.

> Unlocking a Samsung bootloader permanently blows the Knox e-fuse (0x1) and wipes
> userdata. Keep the full stock firmware and a TWRP backup of `efs`/`sec_efs` before
> you touch anything.

## Chapters

| # | Chapter | What you get out of it |
|---|---|---|
| 01 | [Recon & firmware dissection](docs/01-recon-and-firmware.md) | Every fact the tree needs, pulled from the device and stock firmware: props, PIT/partition sizes, boot image header, dtb/dtbo, fstab, VINTF manifest, init scripts, HAL list |
| 02 | [Samsung bootloader, AVB & flashing internals](docs/02-samsung-flashing-internals.md) | Odin/Heimdall, PIT, vbmeta flags, RMM/KG, stock recovery restore, encryption, building flashable tars |
| 03 | [Choosing a strategy](docs/03-strategy.md) | GSI vs. system-only build on stock vendor vs. full vendor build; choosing the branch from your VNDK level; reusing sister-device trees |
| 04 | [Source & manifests](docs/04-source-and-manifests.md) | `repo` setup, local manifests, `lineage.dependencies`, keeping forks rebased |
| 05 | [Kernel](docs/05-kernel.md) | Samsung kernel source, toolchains, disabling RKP/DEFEX/Knox bits, inline kernel build in AOSP, dtb/dtbo, backports needed for newer Android |
| 06 | [Device tree](docs/06-device-tree.md) | Every file of the tree, line by line: BoardConfig, device.mk, product makefile, VINTF, props, overlays/RROs, rootdir, fstab |
| 07 | [Proprietary blobs](docs/07-proprietary-blobs.md) | `proprietary-files.txt` syntax, `extract-files`, `blob_fixup`, patchelf, shims, prebuilt vendor image |
| 08 | [SELinux](docs/08-sepolicy.md) | Bring-up permissive, collecting denials, writing correct policy, neverallows, vendor policy compatibility |
| 09 | [Build & iterate](docs/09-build-and-iterate.md) | lunch/release configs, partial builds, fast push/remount loop, build error triage |
| 10 | [First-boot debugging](docs/10-first-boot-debugging.md) | Bootloader → kernel → init → zygote → system_server → boot complete; how to get logs at each stage on a Samsung |
| 11 | [Subsystem bring-up](docs/11-subsystem-bringup.md) | Display/graphics, audio, RIL/IMS, Wi-Fi, BT, camera, fingerprint (UDFPS), sensors, NFC, GNSS, power/deep sleep, charging |
| 12 | [Uprev: newer Android on an old vendor](docs/12-uprev.md) | VNDK snapshots, FCM levels, removed HALs, kernel requirements (BPF, PSI), shims |
| 13 | [Release: signing & OTA](docs/13-release.md) | Release keys, signed target-files, OTA packages, updater JSON, GPL obligations |

Also:

- [`devices/samsung-a50s/`](devices/samsung-a50s/README.md) — A50s notes, existing community work, and a bring-up checklist
- [`templates/device_samsung_a50s/`](templates/device_samsung_a50s) — a skeleton tree with every value annotated with where it comes from
- [`scripts/device-info.sh`](scripts/device-info.sh) — dump everything relevant from a live device
- [`scripts/unpack-samsung-fw.sh`](scripts/unpack-samsung-fw.sh) — unpack a Samsung firmware AP into raw, mountable images + boot image params
- [`scripts/setup-build-env.sh`](scripts/setup-build-env.sh) — host dependencies (Debian/Ubuntu/Mint)

## Ground truth

When this guide and upstream disagree, upstream wins:

- AOSP: https://source.android.com, code search: https://cs.android.com
- LineageOS build guides (any official device → *Build for yourself*), and
  `vendor/lineage/build/tasks/kernel.mk`, `tools/extract-utils/` in the source tree
- Official Samsung trees in https://github.com/LineageOS (search `samsung`) — the best
  reference for how Samsung-specific problems are solved upstream
- Samsung kernel sources: https://opensource.samsung.com

## License

Docs CC BY-SA 4.0; scripts and templates Apache-2.0.
