# Android ROM Porting Guide (for absolute beginners)

A step-by-step, no-shortcuts guide to building a custom Android ROM (LineageOS or any
other AOSP-based ROM) **from source**, for a phone that has **no official support**.
The running example is the **Samsung Galaxy A50s (SM-A507F, codename `a50s`, Exynos 9611)**,
but every step is written so you can repeat it for any device.

The goal is that you can do this **on your own**: every chapter tells you *where the
information comes from* (official docs, source code, logs, your own phone), so you can
look things up and debug problems yourself instead of guessing.

> ⚠️ **Read this first.** Unlocking the bootloader on a Samsung phone permanently trips
> Knox (Samsung Pay, Secure Folder and some banking apps stop working forever) and
> **wipes all your data**. Flashing the wrong file can soft-brick the phone. You do this
> at your own risk. Always keep a copy of your stock firmware so you can go back.

---

## First, what does "ROM" actually mean here?

| Term | What it is | Can you build it from source? |
|---|---|---|
| **Stock ROM** | The firmware your phone shipped with (Samsung One UI) | **No.** It is closed source. You can only download and reflash it. Samsung *does* publish the **kernel** source. |
| **AOSP** | Google's open-source Android | Yes |
| **Custom ROM** (LineageOS, crDroid, PixelOS, …) | AOSP + extra features | Yes |
| **GSI** (Generic System Image) | One prebuilt `system.img` that boots on any Treble phone | You can download or build it |

So "building a ROM from scratch" in practice means: **take AOSP/LineageOS source + add
the pieces that are specific to your phone (device tree, kernel, vendor blobs) + compile.**
Those phone-specific pieces are what "porting" really is.

---

## The roadmap

```
 ┌───────────────────────────┐
 │ 1. Learn the vocabulary    │  docs/00-glossary.md
 └─────────────┬─────────────┘
 ┌─────────────▼─────────────┐
 │ 2. Get the right PC        │  docs/01-prerequisites.md
 └─────────────┬─────────────┘
 ┌─────────────▼─────────────┐
 │ 3. Study your phone        │  docs/02-know-your-device.md
 └─────────────┬─────────────┘
 ┌─────────────▼─────────────┐
 │ 4. Unlock + custom recovery│  docs/03-unlock-and-recovery.md
 └─────────────┬─────────────┘
               │
     ┌─────────┴──────────┐
     ▼                    ▼
 EASY PATH            REAL PATH
 Flash a GSI          Build from source
 docs/04-gsi.md       ┌──────────────────────────────┐
                      │ 5. Build environment          │ docs/05-build-environment.md
                      │ 6. Download source (repo)     │ docs/06-sync-source.md
                      │ 7. Device tree/kernel/vendor  │ docs/07-device-tree.md
                      │ 8. Compile                    │ docs/08-compile.md
                      │ 9. Flash, boot, debug         │ docs/09-flash-and-debug.md
                      └──────────────────────────────┘
               │
 ┌─────────────▼─────────────┐
 │ 10. Solving problems alone │  docs/10-debug-without-help.md
 └───────────────────────────┘
```

**Strong advice:** do the easy path (GSI) first. It teaches you unlocking, flashing and
recovering from a bad flash in an afternoon, before you invest days in a source build.

## Repository layout

```
docs/                       The guide, chapter by chapter
devices/samsung-a50s/       Worked example: everything specific to the Galaxy A50s
templates/device_samsung_a50s/
                            A commented skeleton device tree you can copy and adapt
scripts/
  setup-build-env.sh        Installs build dependencies on Ubuntu/Debian/Mint
  device-info.sh            Reads the facts you need from your phone over adb
```

## Realistic time and hardware budget

| | Minimum | Comfortable |
|---|---|---|
| RAM | 16 GB (+ 32 GB swap/zram) | 32–64 GB |
| Free disk (SSD!) | 300 GB | 500 GB+ |
| CPU | 4 cores | 8+ cores |
| First source download | ~100 GB, hours | |
| First full build | 4–10 h | 1–2 h |
| Your first *booting* port | days to weeks | |

## Official sources this guide is based on

Bookmark these. They are the "ground truth" you check whenever something here goes out of date.

- AOSP docs: https://source.android.com
- LineageOS wiki and build guides: https://wiki.lineageos.org (pick any officially supported device → "Build for yourself")
- LineageOS source: https://github.com/LineageOS
- Project Treble / GSI docs: https://source.android.com/docs/core/tests/vts/gsi
- Samsung kernel source: https://opensource.samsung.com (search your model, e.g. `SM-A507F`)
- XDA Forums, device section for your phone: https://xdaforums.com

## License

Documentation: CC BY-SA 4.0. Scripts and templates: Apache-2.0 (same as AOSP).
