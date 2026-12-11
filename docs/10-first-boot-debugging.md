# 10 — First-boot debugging

Work out **which stage** died, then use the tool for that stage.

```
bootloader ─► kernel ─► first-stage init ─► second-stage init ─► servicemanager/HALs
          ─► zygote ─► system_server ─► SystemUI/launcher ─► sys.boot_completed=1
```

## 10.1 Preparation (do this before the first flash)

- **Samsung debug level**: on stock, dial `*#9900#` → *Debug level* → **MID**. A kernel
  panic then drops into **Upload mode** with the panic reason on screen instead of
  silently rebooting. (Setting persists in a param partition; re-check after firmware flashes.)
- **pstore/ramoops**: enable in kernel (ch. 05.3) and make sure the DTS has a
  `ramoops` reserved-memory node (Samsung kernels often have `sec_debug`/`sec_log` with
  `/proc/last_kmsg` instead). After a crash, boot TWRP and:
  ```bash
  adb shell ls /sys/fs/pstore/ ; adb pull /sys/fs/pstore/console-ramoops-0
  adb shell cat /proc/last_kmsg > last_kmsg.txt
  ```
- **Unencrypted /data** (drop `fileencryption=` for now) so TWRP can read what your
  debug services wrote.
- **adb as early as possible**: `userdebug`, and for the very first boots:
  ```make
  PRODUCT_SYSTEM_DEFAULT_PROPERTIES += ro.adb.secure=0 persist.sys.usb.config=adb
  ```
  plus a working `init.<hw>.usb.rc` (configfs gadget on Exynos: copy stock, verify
  `sys.usb.controller` and the UDC name under `/sys/class/udc/`).
- **Boot-time logcat to /data** (bring-up only, permissive):
  ```
  # rootdir/etc/init.debug.rc
  on post-fs-data
      start bootlog
  service bootlog /system/bin/logcat -b all -D -f /data/local/tmp/boot.log -r 4096 -n 4
      user root
      group root
      oneshot
      seclabel u:r:su:s0    # su domain exists on userdebug; permissive anyway
  ```

## 10.2 Stage-by-stage

### Stuck on Samsung logo / straight back to download mode

Bootloader rejected or couldn't parse the image.

- Download mode messages: "Only official released binaries…" → vbmeta/RMM (ch. 02).
  "SECURE CHECK FAIL: boot" → vbmeta not disabled for that partition.
- Wrong header version, offsets, pagesize, missing/extra dtb → compare
  `unpack_bootimg --format=mkbootimg` of **your** boot.img with stock's, field by field.
- Image exceeds partition size.
- Isolate: repack the stock kernel+dtb with your ramdisk, or your kernel with stock
  ramdisk, with `mkbootimg` and flash — find which half is wrong.

### Kernel panic / reboot within seconds

Upload mode screen (debug level MID) or `last_kmsg`/pstore after rebooting to recovery.

- Panic in a driver probe → DTS/defconfig mismatch (wrong revision dtb, sister-device
  driver enabled). Compare `dmesg` from stock up to the same point.
- `Kernel panic - not syncing: VFS: Unable to mount root fs` / `init` not found →
  SAR/first-stage mismatch: check `skip_initramfs`/`androidboot.force_normal_boot`,
  whether the ramdisk must contain first-stage init, and fstab `first_stage_mount` entries.
- `init: init first stage started!` then reboot → first-stage mount failure; pstore
  will show `init: Failed to mount required partitions early` — fstab path/fs type, or
  fstab not found (`androidboot.fstab_suffix`, `ro.hardware`, DT `firmware/android/fstab`).
- `init: Unable to load SELinux policy` / reboots to recovery → policy issue (ch. 08.5),
  vendor `plat_sepolicy_vers.txt` mapping missing, or `ALWAYS_ENFORCE` with a broken policy.

### Boot animation forever (or no animation, black screen, adb up)

This is where most time goes. adb should work by now.

```bash
adb wait-for-device
adb shell getprop | grep -E 'init.svc|boot_completed|bootanim'
adb shell getprop | grep 'init.svc.*restarting'   # crash-looping services
adb logcat -b crash -d
adb shell ls /data/tombstones && adb pull /data/tombstones
adb logcat -b all -d > logcat.txt
adb shell dmesg > dmesg.txt
```

Look for, in order:

1. **Crash-looping HALs/daemons** (`init: Service 'x' … exited with status`) → missing
   libs (`CANNOT LINK EXECUTABLE`), missing firmware, permissions/SELinux, wrong `.rc`.
2. **HAL registration failures** → VINTF (ch. 06.4).
3. **surfaceflinger**: `Composer` / `hwcomposer` failing, `EGL` not loading (`ro.hardware.egl`,
   missing Mali blobs, gralloc version mismatch) → no display = boot anim never shows or
   is black.
4. **zygote** crashes: `Fatal signal` in `app_process`; ART/dex2oat issues, missing 32-bit
   libs, `libhwui` / renderer issues (try `debug.hwui.renderer=opengl`).
5. **system_server** crash loop: `*** FATAL EXCEPTION IN SYSTEM PROCESS` — read the Java
   stack trace. Common: a service waiting forever on a HAL
   (`Waited one second for android.hardware.xyz…`), `PackageManager` failing on a bad
   overlay, `StorageManagerService`/vold with encryption, `keystore`/keymaster failure.
6. **Watchdog**: `Watchdog: *** WATCHDOG KILLING SYSTEM PROCESS: Blocked in …` — the
   thread named tells you which HAL is hanging.

Bisect services: comment out a suspicious vendor service in its `.rc` (with `disabled`)
and see if boot completes; re-enable one by one.

### Boots, setup wizard loops or crashes

Usually GApps/permissions (`privapp-permissions` allowlist errors in logcat:
`Privileged permissions not in privapp-permissions allowlist` → fatal on userdebug),
or a missing feature/overlay.

## 10.3 Tools

```bash
adb shell lshal                          # HIDL: what registered, which pids
adb shell lshal debug <fqname>/default   # HAL-specific dumps
adb shell dumpsys -l                     # binder services
adb shell dumpsys <service>
adb shell ps -AZ | grep -v ':s0 '        # processes + SELinux domains
adb shell cat /proc/<pid>/maps | grep .so  # what a process actually loaded
adb shell debuggerd -b <pid>             # backtrace a hung process
adb shell simpleperf / perfetto          # later: performance
adb bugreport                            # everything, zipped
```

Keep a `bringup-log.md`: date, change, result, link to the log. You'll need it when a
regression shows up weeks later.
