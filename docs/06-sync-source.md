# 6. Download the source

## 6.1 Choose the Android version (branch)

Pick the branch based on **what your device tree supports**, not "the newest". If the
best tree you found for your chip is on `lineage-21`, build `lineage-21` first.
Upgrading to a newer version is a separate project.

List branches: https://github.com/LineageOS/android/branches

## 6.2 Initialise and sync

```bash
mkdir -p ~/android/lineage && cd ~/android/lineage
repo init -u https://github.com/LineageOS/android.git -b lineage-21.0 --git-lfs
repo sync -c -j$(nproc --all) --force-sync --no-clone-bundle --no-tags
```

- Replace `lineage-21.0` with your chosen branch.
- For another ROM, use its manifest URL instead (every ROM's GitHub has a README with
  the exact `repo init` line).
- If sync fails partway, run the same `repo sync` again — it resumes.

## 6.3 Add your device repositories with a local manifest

Instead of cloning device repos by hand, list them in a local manifest so `repo sync`
manages them:

```bash
mkdir -p .repo/local_manifests
nano .repo/local_manifests/a50s.xml
```

```xml
<?xml version="1.0" encoding="UTF-8"?>
<manifest>
  <!-- Remotes: where the repos live. Replace with the real owners you found in chapter 2. -->
  <remote name="dev" fetch="https://github.com/" />

  <!-- Device-specific tree -->
  <project path="device/samsung/a50s"
           name="SOME_USER/android_device_samsung_a50s"
           remote="dev" revision="lineage-21" />

  <!-- Common tree for the SoC (if the device tree inherits one) -->
  <project path="device/samsung/universal9611-common"
           name="SOME_USER/android_device_samsung_universal9611-common"
           remote="dev" revision="lineage-21" />

  <!-- Kernel source -->
  <project path="kernel/samsung/universal9611"
           name="SOME_USER/android_kernel_samsung_universal9611"
           remote="dev" revision="lineage-21" />

  <!-- Proprietary blobs -->
  <project path="vendor/samsung/a50s"
           name="SOME_USER/proprietary_vendor_samsung_a50s"
           remote="dev" revision="lineage-21" />
  <project path="vendor/samsung/universal9611-common"
           name="SOME_USER/proprietary_vendor_samsung_universal9611-common"
           remote="dev" revision="lineage-21" />
</manifest>
```

Then `repo sync` again.

**How do I know the exact paths?** Open the device tree's `BoardConfig.mk` and `*.mk`
files: lines such as `$(call inherit-product, device/samsung/universal9611-common/common.mk)`,
`TARGET_KERNEL_SOURCE := kernel/samsung/universal9611` and
`$(call inherit-product, vendor/samsung/a50s/a50s-vendor.mk)` tell you exactly which
folders must exist. Many trees also include a `lineage.dependencies` file listing them.
