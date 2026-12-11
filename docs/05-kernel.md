# 05 — Kernel

## 5.1 Sources

1. **Samsung's release**: https://opensource.samsung.com → `SM-A507F` → pick the
   archive matching your firmware build. Contains `Kernel.tar.gz` and
   `README_Kernel.txt` (toolchain + defconfig used). Import it into git immediately as a
   single "Import SM-A507F_xxx source" commit so every later change is a diff.
2. **Community kernels for the SoC** (Exynos 9611 has unified kernels covering several
   devices, with Samsung's fs modifications reverted, CAF/upstream merges, etc.). Prefer
   one that already supports a sister device; then add your defconfig and DTS.

Check the base: `make kernelversion` → A50s ships 4.14.x. That determines which
backports you'll need for newer Android (§5.6).

## 5.2 Toolchain

Samsung 4.14 kernels of this era were built with AOSP clang + GCC 4.9 binutils
(`aarch64-linux-android-4.9`) — see README_Kernel.txt. Inside the Lineage build the
kernel is built by `vendor/lineage/build/tasks/kernel.mk` with the prebuilt clang.
Knobs (read the top of `kernel.mk` on your branch for the authoritative list):

```make
TARGET_KERNEL_SOURCE := kernel/samsung/universal9611
TARGET_KERNEL_CONFIG := a50s_defconfig            # can be a list: base + fragments
TARGET_KERNEL_CLANG_COMPILE := true               # default on recent branches
TARGET_KERNEL_CLANG_VERSION := r416183b           # pin if newest clang breaks the build
TARGET_KERNEL_NO_GCC := true                      # pure LLVM (needs a kernel that supports it)
TARGET_KERNEL_LLVM_BINUTILS := false              # use GNU as/ld if LLVM IAS/lld breaks an old kernel
TARGET_KERNEL_ADDITIONAL_FLAGS := DTC_EXT=$(shell pwd)/prebuilts/misc/linux-x86/dtc/dtc
BOARD_KERNEL_IMAGE_NAME := Image                  # or Image.gz / Image.gz-dtb
```

Build the kernel standalone first to separate kernel problems from tree problems:

```bash
cd kernel/samsung/universal9611
export ARCH=arm64 SUBARCH=arm64
export PATH=$ANDROID_BUILD_TOP/prebuilts/clang/host/linux-x86/clang-rXXXX/bin:$PATH
make O=out CC=clang LLVM=1 LLVM_IAS=0 CROSS_COMPILE=aarch64-linux-gnu- \
     CLANG_TRIPLE=aarch64-linux-gnu- a50s_defconfig
make O=out CC=clang LLVM=1 LLVM_IAS=0 CROSS_COMPILE=aarch64-linux-gnu- \
     CLANG_TRIPLE=aarch64-linux-gnu- -j$(nproc) 2>&1 | tee build.log
```

Typical failures with newer clang on 4.14 Samsung trees: `-Werror` on new warnings
(drop `-Werror` from the offending Makefiles or fix), `__attribute__((section))` and
`asm goto` issues, missing `-fno-stack-protector` in vdso, `DTC` too old/new (use the
kernel's `scripts/dtc` or set `DTC_EXT`), python2-only scripts in the tree.

## 5.3 Defconfig changes for a custom ROM on Samsung

Samsung kernels contain security features that assume the stock system and will
break or block a custom ROM. Typical set to turn **off** (names vary by kernel; grep
`arch/arm64/configs/<yours>_defconfig` and `security/`):

| Option(s) | Why |
|---|---|
| `CONFIG_SECURITY_SELINUX_ALWAYS_ENFORCE`, `CONFIG_ALWAYS_ENFORCE` | Ignores `androidboot.selinux=permissive`; you need permissive for bring-up |
| `CONFIG_SECURITY_DEFEX` | Blocks setuid/root from non-allowlisted binaries; breaks su, some daemons |
| `CONFIG_PROCA`, `CONFIG_FIVE`, `CONFIG_FIVE_*` | Samsung integrity/attestation tied to stock binaries |
| `CONFIG_UH`, `CONFIG_UH_RKP`, `CONFIG_RKP_*`, `CONFIG_KDP_*` | Hypervisor-based kernel protection; incompatible with some modifications and custom kernels on unlocked devices |
| `CONFIG_SEC_RESTRICT_ROOTING`, `CONFIG_SEC_RESTRICT_SETUID`, `CONFIG_SEC_RESTRICT_FORK` | Root restriction |
| `CONFIG_KNOX_NCM`, `CONFIG_KNOX_KAP` and similar | Knox-only features |
| `CONFIG_SAMSUNG_PRODUCT_SHIP` | Compiles out debug features; turn off for bring-up |

And turn **on** what Android/your debugging needs:

```
CONFIG_IKCONFIG=y CONFIG_IKCONFIG_PROC=y        # /proc/config.gz: lets you verify what's actually running
CONFIG_PSTORE=y CONFIG_PSTORE_CONSOLE=y CONFIG_PSTORE_RAM=y CONFIG_PSTORE_PMSG=y
                                                # ramoops; needs a reserved-memory node in DTS (ch. 10)
CONFIG_DEBUG_FS=y                               # wakeup_sources, clk, etc. during bring-up
```

Generate with `make savedefconfig` after editing via `menuconfig`, so the defconfig
stays minimal and diff-able. Alternatively keep Samsung's defconfig untouched and add a
fragment: `TARGET_KERNEL_CONFIG := exynos9611-a50sxx_defconfig lineage.config`.

## 5.4 DTB / DTBO in the build

Depending on what §01.4 told you:

```make
# dtb inside boot.img (header v2+)
BOARD_INCLUDE_DTB_IN_BOOTIMG := true
BOARD_PREBUILT_DTBIMAGE_DIR := $(KERNEL_OUT)/arch/arm64/boot/dts/exynos   # or prebuilt
# separate dtbo partition
BOARD_KERNEL_SEPARATED_DTBO := true
BOARD_DTBOIMG_PARTITION_SIZE := <from PIT>
# recovery_dtbo inside recovery.img (header v1/v2 on non-A/B)
BOARD_INCLUDE_RECOVERY_DTBO := true
```

Many Exynos Samsung trees instead build a custom `dtb.img`/`dtbo.img` with Samsung's
`mkdtimg` config (`*.cfg` listing dtbs with `id`/`rev`/`custom` fields) through a small
`Android.mk` in the device tree, because the bootloader picks entries by board
revision. Copy that mechanism from a sister tree rather than reinventing it, and make
sure every hardware revision that exists in the field has an entry.

## 5.5 Prebuilt kernel for first boot

If the source kernel doesn't boot yet, separate the problems:

```make
TARGET_PREBUILT_KERNEL := $(DEVICE_PATH)/prebuilt/Image     # stock kernel from boot.img
BOARD_PREBUILT_DTBOIMAGE := $(DEVICE_PATH)/prebuilt/dtbo.img
```

The stock kernel still has `ALWAYS_ENFORCE`/DEFEX active, so SELinux will be enforcing
from the first boot and your sepolicy has to be good enough to get through init. Binary-
patching the stock kernel isn't worth the effort — treat the prebuilt only as a way to
validate the rest of the tree, and get the source kernel booting as soon as possible.

## 5.6 Kernel features newer Android expects

Check `kernel/configs/<android-version>/android-4.14/android-base.conf` in AOSP
(`kernel/configs` repo) and the VINTF kernel requirements; the important practical ones:

| Feature | Needed by | Symptom when missing |
|---|---|---|
| eBPF (`CONFIG_BPF_SYSCALL`, `CONFIG_CGROUP_BPF`, `CONFIG_BPF_JIT`, `CONFIG_NETFILTER_XT_MATCH_BPF`, …) + backported helpers | bpfloader, netd traffic accounting (mandatory from Android 12/13 on 4.14+) | netd/bpfloader crash loop, no network, boot stalls |
| `CONFIG_PSI` | lmkd PSI mode (Android 10+) | lmkd falls back/crashes; set `ro.lmk.use_psi=false` as a stopgap |
| binder: `CONFIG_ANDROID_BINDER_IPC`, binderfs, `BINDER_IPC_32BIT` off, newer ioctls (`BINDER_FREEZE`, `BINDER_GET_FROZEN_INFO`) | servicemanager / app freezer | freezer disabled (harmless) or binder errors |
| `CONFIG_USERFAULTFD` | ART concurrent compacting GC (Android 13+/14) | ART falls back to old GC — fine |
| `CONFIG_FS_ENCRYPTION` v2 / `CONFIG_FS_ENCRYPTION_INLINE_CRYPT`, `CONFIG_DM_DEFAULT_KEY` | FBE v2, metadata encryption | vold fails, "Encryption unsuccessful" |
| `CONFIG_INCREMENTAL_FS` | incremental installs | optional |
| f2fs/ext4 features (casefolding, project quota) | Android 11+ fstab defaults | userdata mount failure; adjust fstab flags or backport |
| `CONFIG_UCLAMP_TASK` (5.x) | perf hints | optional |

Backports are taken from: other maintained 4.14 kernels for Samsung/Exynos devices that
run newer LineageOS, the `android-4.14-stable` common kernel branch, and upstream
stable. Cherry-pick by subsystem, build, boot, verify (`/proc/config.gz`, `bpftool`,
logcat of `bpfloader`/`netd`).

## 5.7 Verifying the running kernel

```bash
adb shell cat /proc/version          # your build string, not Samsung's
adb shell zcat /proc/config.gz | grep -E "ALWAYS_ENFORCE|DEFEX|PSI|BPF_SYSCALL"
adb shell getenforce
adb shell dmesg | grep -iE "error|fail|warn" | head -100
```
