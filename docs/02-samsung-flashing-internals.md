# 02 — Samsung bootloader, AVB & flashing internals

## 2.1 Bootloader unlock and its states

- **OEM unlocking** appears only when RMM/KnoxGuard state allows it. On a new or
  freshly flashed device KG can be in a "prenormal" state; it must stay online for a
  period before the toggle appears. Changing date/time to work around it is unreliable
  and not needed — just wait.
- Unlock: download mode (Vol Up + Vol Down + USB) → long-press Vol Up → confirm. This
  wipes userdata.
- After unlock, **OEM unlocking must stay enabled** and re-checked after first boot of
  any stock firmware; on some firmwares RMM can relock the ability to boot custom
  binaries if the device never phones home. The usual symptom is "Only official
  released binaries are allowed to be flashed (RECOVERY)". Fix: reflash stock, connect
  online, let it settle.
- Download mode header lines worth reading: `KG STATE`, `OEM LOCK` (ON/OFF, `(U)`),
  `FRP LOCK`, `CURRENT BINARY` (Samsung official / Custom), `WARRANTY VOID`.

## 2.2 Bootloader binary revision (anti-rollback)

The 5th character from the end of the build number (e.g. `A507FXXU**5**…`) is the
bootloader revision ("bit"/"binary"). You **cannot** flash BL/firmware with a lower
revision. Anything you ship must work with the bootloader on the device; when you
build against a given vendor firmware, document which bit it needs.

## 2.3 AVB on Samsung

Samsung bootloaders verify `boot`/`recovery`/`dtbo` according to `vbmeta`. To boot
custom images you flash a vbmeta with verification disabled:

```bash
avbtool make_vbmeta_image --flags 3 --padding_size 4096 --output vbmeta_disabled.img
# flags: 1 = HASHTREE_DISABLED, 2 = VERIFICATION_DISABLED, 3 = both
```

Some devices also have `vbmeta_samsung`/`vbmeta_system`; check the PIT and flash
disabled images for each the bootloader chains.

In the ROM itself most Samsung trees set `BOARD_AVB_ENABLE := false`; a few set
AVB with test keys and disable verification flags. Either way your release zip should
not overwrite vbmeta with an enforcing one.

## 2.4 Flash tools

**Odin** expects a tar (optionally `.tar.md5`) whose member names match PIT
`Flash Filename`s:

```bash
lz4 -B6 --content-size recovery.img recovery.img.lz4  # Odin 3.14+ accepts lz4; raw .img is fine too
tar -H ustar -c recovery.img vbmeta.img > twrp-a50s.tar
md5sum -t twrp-a50s.tar >> twrp-a50s.tar && mv twrp-a50s.tar twrp-a50s.tar.md5
```

**Heimdall** (or the more maintained forks, e.g. Grimler's) talks to the same protocol
from Linux; partition names are PIT `Partition Name`s:

```bash
heimdall flash --RECOVERY recovery.img --VBMETA vbmeta_disabled.img --no-reboot
heimdall flash --BOOT boot.img --no-reboot       # kernel iterations
```

Kernel iteration loop without recovery: build `bootimage`, `heimdall flash --BOOT`,
reboot. For a `super` device use `fastbootd` from the custom recovery.

## 2.5 Stock recovery restore and encryption

- Stock Android regenerates the recovery partition from `recovery-from-boot.p` /
  `install-recovery.sh` on first boot. After flashing a custom recovery **boot straight
  into it** (Vol Down + Power until screen off → immediately Vol Up + Power, cable in).
- Stock userdata is FBE with keys bound to Samsung's keymaster/TEE and the stock
  system. Your ROM can't read it: **format data** when switching.
- "Multidisabler"-style zips (by ianmacd and others) patch the stock vendor fstab to
  drop `fileencryption=`/`avb` flags, remove `recovery-from-boot.p`, and disable
  vaultkeeper, proca, wsm, etc. Read one — it's a compact list of every Samsung
  mechanism that interferes with custom ROMs on stock firmware.

## 2.6 What your ROM zip flashes on Samsung

A LineageOS-style zip installs `boot`, `system` (`vendor` if built), `dtbo` if built,
and nothing else. Firmware partitions (BL, CP/modem, `cm`, `keystorage`, TEE, `up_param`,
etc.) stay whatever stock version the user flashed. That's why release notes say
"requires stock firmware XYZ" — your vendor blobs and kernel must match it. If you
build a full vendor from blobs, extract them from that exact firmware.

## 2.7 Recovery for your bring-up

Build Lineage recovery from your own tree (`m recoveryimage`) once the tree exists —
it guarantees fstab and kernel match. Until then use an existing TWRP for the device.
Things TWRP needs on Samsung Exynos for bring-up work:

- ADB in recovery (you'll pull logs from it constantly)
- MTP or at least `adb push`
- Access to `/sys/fs/pstore` or `/proc/last_kmsg`
- Mounting unencrypted `/data` (so you can read files your debug services wrote)
