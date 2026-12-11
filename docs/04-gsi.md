# 4. The easy path: flash a GSI

If `ro.treble.enabled` is `true`, you can boot an almost-stock Android or LineageOS
**without compiling anything**. Do this first: it proves your unlock, recovery and
flashing workflow work, and it shows you which hardware already works with your vendor
blobs — and which doesn't (that list is exactly what your source port has to fix).

## 4.1 Pick the right GSI

Your choice depends on facts from chapter 2:

| Fact | Pick |
|---|---|
| `ro.product.cpu.abi` = `arm64-v8a` | `arm64` |
| A-only vs A/B | Modern GSIs are system-as-root and work for both; follow the GSI's own docs |
| `ro.vndk.version` | GSI Android version should be **≥** your vendor version |
| Want Google apps? | `gapps` / `vanilla` variants |

Sources:
- Google's official GSIs: https://developer.android.com/topic/generic-system-image/releases
- Community LineageOS / AOSP GSIs (e.g. TrebleDroid-based builds by known maintainers, linked from XDA's "Treble-Enabled Device Development" forum).

## 4.2 Flash it (Samsung, via TWRP)

1. Copy the GSI (`system.img`, decompressed from `.xz`/`.zip`) to the phone or an SD card.
2. TWRP → Wipe → Advanced → wipe **Dalvik/ART cache, Cache, Data** (and **System**).
3. TWRP → Install → *Install Image* → select `system.img` → **System Image** partition.
   (If your device uses a `super` partition, flash with fastbootd or follow the maintainer's
   instructions instead.)
4. Flash the vbmeta-disabled image / multidisabler again if required.
5. Format Data (`yes`), reboot.

First boot can take 5–15 minutes.

## 4.3 Record what works

Make a table: calls, SMS, mobile data, Wi-Fi, Bluetooth, camera (front/back/video),
audio (speaker/earpiece/mic/headphones), fingerprint, NFC, GPS, sensors, brightness,
vibration, charging, deep sleep (battery drain overnight). Everything broken here
points at a vendor/HAL/kernel problem you'll meet again in your source build.
