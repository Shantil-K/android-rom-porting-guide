# Worked example: Samsung Galaxy A50s

> Always verify these values on *your* phone with `scripts/device-info.sh` — region
> variants differ.

## Device facts

| | |
|---|---|
| Models | SM-A507F (global), SM-A507FN (Europe), SM-A5070 (China) |
| Codename | `a50s` |
| SoC | Samsung Exynos 9611 (platform `universal9611`) |
| CPU ABI | arm64-v8a |
| Launched with | Android 9 (One UI 1.5) → Treble **required** |
| Last official update | Android 11 (One UI 3.1) |
| Partition scheme | A-only, system-as-root, no `super` partition (verify!) |
| Flash tool | Odin / Heimdall (no fastboot) |
| Sister devices (same SoC) | Galaxy M21, M31, M31s, F41, A51 (4G), Tab S6 Lite; very similar: A50 (Exynos 9610) |

## Plan of attack for the A50s

1. **Back up / save firmware.** Download the latest full firmware for your model + CSC
   with a Samsung firmware downloader such as *Bifrost* or *samloader* (open source,
   search GitHub). Save it.
2. **Unlock + recovery** — docs/03. Look in the XDA "Galaxy A50s" forum for a TWRP or
   OrangeFox build for `a50s`; the thread will include the vbmeta instructions.
3. **GSI first** — docs/04. Use an `arm64` system-as-root GSI. Note what's broken.
4. **Look for trees** — docs/02 §2.4. Search GitHub for:
   - `android_device_samsung_a50s`
   - `universal9611-common` / `exynos9611-common`
   - `android_kernel_samsung_universal9611` / `exynos9611`
   - the A50 (`a50`, Exynos 9610) and M21/M31 trees as sister references
   Exynos 9610/9611 has had active community development, so there is a good chance
   you're in situation A, B or C from chapter 7, not D.
5. **Kernel source**: https://opensource.samsung.com → `SM-A507F` → pick the version
   matching your firmware's build number (Settings → About → Software information).
6. **Sync + build** — docs/05, 06, 08. Use the branch the trees support.
7. **Flash + debug** — docs/09.

## A50s-specific gotchas to watch for

- **Fingerprint** is an under-display optical sensor: needs its HAL blobs plus display
  brightness/"FOD" handling — typically one of the last things to work.
- **Encryption**: Samsung's stock encryption isn't readable by custom recoveries →
  Format Data when switching between stock and custom.
- **Stock recovery restore**: booting stock Android once can replace your custom
  recovery — boot straight into recovery after flashing.
- **Knox / RMM**: if "OEM unlocking" is missing, keep the phone online for some days.
- **Vendor version**: vendor is Android 11-based (VNDK 30). Very new Android versions on
  this vendor need more patches/shims — start with an Android version that existing
  9611 trees already support.

## Example lunch / build

```bash
source build/envsetup.sh
lunch lineage_a50s-userdebug        # or lineage_a50s-<release>-userdebug on newer branches
m bacon -j$(nproc --all)
ls out/target/product/a50s/*.zip
```
