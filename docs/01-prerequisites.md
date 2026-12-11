# 1. Prerequisites

## Skills you need (and how to get them)

You do not need to be a programmer, but you **must** be comfortable with:

1. **The Linux terminal** — `cd`, `ls`, `cp`, `mv`, `grep`, `find`, editing files with
   `nano` or `vim`. Learn: run `man <command>` and read it; work through "The Linux
   Command Line" by William Shotts (free online).
2. **Git basics** — `clone`, `checkout`, `log`, `diff`, `cherry-pick`. Learn: https://git-scm.com/book
3. **Reading error messages** — patient, line-by-line. See chapter 10.
4. **Basic Makefile syntax** — `VAR := value`, `VAR += value`, `$(call ...)`. AOSP device
   trees are mostly variable assignments. Read a few existing trees and you'll learn the
   pattern.

## Hardware

| | Minimum | Recommended |
|---|---|---|
| OS | 64-bit Linux (Ubuntu 22.04/24.04 LTS, Debian, Linux Mint) | same |
| RAM | 16 GB + swap/zram | 32 GB+ |
| Disk | 300 GB free, **SSD** | 500 GB+ NVMe |
| Internet | Stable; ~100 GB download | |

Windows/macOS: use a real Linux install or dual-boot. WSL2 works but is slow and
painful for beginners; a VM is not recommended (disk and RAM). macOS is not supported
for building current Android.

## Things to have for the phone

- A **good USB cable** (data, not charge-only).
- Your **stock firmware** for your exact model and region, saved somewhere safe
  (see `devices/samsung-a50s/README.md`).
- **Odin** (Windows) or **Heimdall** (Linux) to flash Samsung images.
- **adb** and **fastboot** (`platform-tools`): https://developer.android.com/tools/releases/platform-tools
- A **backup** of everything on the phone. It will be wiped.
- Ideally a **second phone** to read guides on while yours is in pieces.

## Mindset

- Expect the first 5–20 builds not to boot. That is normal; each failure produces a log
  that tells you what to fix.
- Write down everything you do in a notes file. You *will* need to redo it.
- Change one thing at a time.
