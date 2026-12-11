# 9. Flash, boot and debug

## 9.1 Flash

1. Reboot to your custom recovery (ideally the LineageOS recovery built with your ROM:
   `out/target/product/a50s/recovery.img`, or TWRP).
2. Factory reset / Format data (first install only).
3. Flash the zip:
   - LineageOS recovery: *Apply update → Apply from ADB*, then on the PC
     `adb sideload out/target/product/a50s/lineage-*.zip`
   - TWRP: copy the zip to the phone and *Install*.
4. (Optional) Flash GApps immediately after, **before** first boot.
5. Reboot. First boot: up to 15 minutes.

## 9.2 It doesn't boot — where to look

| Symptom | Where to look | Likely area |
|---|---|---|
| Stuck on Samsung logo, reboots to download mode | Nothing in Android; kernel never started | vbmeta not disabled, wrong boot image header version, kernel/dtb mismatch |
| Kernel panics, reboots loop | Recovery: `cat /sys/fs/pstore/console-ramoops*` or `/proc/last_kmsg` | Kernel, dtb, init crash |
| Boot animation forever | `adb logcat` (adb is usually up during boot animation on `userdebug`) | Missing blob, HAL crash, SELinux, crashing system_server |
| Boots, but X doesn't work | `adb logcat`, `adb shell dmesg` | That HAL's blobs, permissions, sepolicy, init.rc service |

Useful commands:

```bash
adb wait-for-device logcat -b all > logcat.txt        # all buffers, from boot
adb shell dmesg > dmesg.txt
adb logcat | grep -iE "fatal|crash|died|not found|avc: denied"
adb shell getprop | grep init.svc                    # which services are running / restarting
adb shell lshal                                       # registered HALs
```

## 9.3 Fix loop

```
read log → find first real error → form one hypothesis → change one thing
     ↑                                                          │
     └──────────── rebuild the smallest target ← reflash ←──────┘
```

Rebuild only what changed (`m bootimage`, `m vendorimage`…) and flash single images
with Heimdall/TWRP instead of the full zip — iterations go from hours to minutes.

## 9.4 Ready to share?

- SELinux enforcing, no permanent denials.
- Calls, data, Wi-Fi, BT, camera, audio, fingerprint, sensors, GPS all tested.
- Overnight battery drain test (deep sleep works).
- Publish your device/kernel/vendor trees on GitHub (GPL requires kernel source if you
  distribute a kernel binary).
