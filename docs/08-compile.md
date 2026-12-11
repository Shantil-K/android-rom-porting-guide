# 8. Compile

```bash
cd ~/android/lineage
source build/envsetup.sh
```

## 8.1 Choose the target

```bash
# Unofficial devices: lunch directly.
lunch lineage_a50s-userdebug
```

Recent LineageOS / AOSP versions add a **release config** to the lunch target, e.g.
`lineage_a50s-ap2a-userdebug` or `lineage_a50s-bp1a-userdebug`. Run `lunch` with no
arguments, or check `build/release/` and your branch's official build guide, to see the
exact format for your branch.

`breakfast a50s` also works for LineageOS **if** the device is official or your trees
include a `lineage.dependencies` file — it fetches dependencies for you.

## 8.2 Build

```bash
m bacon -j$(nproc --all)       # LineageOS: full flashable zip
# or
mka bacon                      # same, using all cores
# other ROMs: check their README (often "m <romname>" or "mka bacon")
```

Faster partial builds while debugging:

```bash
m bootimage          # only boot.img (kernel changes)
m recoveryimage      # only recovery
m systemimage        # only system.img
m vendorimage        # only vendor.img
m <module_name>      # a single app/library
```

## 8.3 Output

```
out/target/product/a50s/
  lineage-21.0-YYYYMMDD-UNOFFICIAL-a50s.zip   ← flash this in recovery
  boot.img
  recovery.img (if built)
  system.img, vendor.img …
```

## 8.4 When the build fails

1. **Scroll up to the FIRST error**, not the last line. `grep -n "error:\|FAILED:" out/error.log`
   (Soong writes errors to `out/error.log`).
2. Typical errors and their meaning:

| Message | Usual cause |
|---|---|
| `No rule to make target 'vendor/...'` | Missing blob or vendor repo — check local manifest / re-extract. |
| `Cannot locate config makefile for product "lineage_a50s"` | `AndroidProducts.mk` wrong, or the device folder path is wrong. |
| `module "X" not found` / `depends on undefined module` | Package listed in `device.mk` that doesn't exist on this branch; remove or replace it. |
| `Killed` / `ninja: build stopped` without error | Out of RAM — add swap, reduce `-j`. |
| `ERROR: ... ELF prebuilts ... dependencies` | Prebuilt blob links to a lib not present → add `ALLOW_MISSING_DEPENDENCIES := true` *temporarily* to diagnose, or add the missing blob. |
| Kernel `error: implicit declaration` etc. | Kernel/toolchain mismatch; check which clang the tree expects (`TARGET_KERNEL_CLANG_VERSION`). |
| `sepolicy` / `neverallow` violation | A `.te` rule breaks a global rule; rewrite it more narrowly. |

3. Clean only what's needed: `m installclean` (keeps compiled objects) before full
   `m clean` / deleting `out/` (hours to rebuild).
