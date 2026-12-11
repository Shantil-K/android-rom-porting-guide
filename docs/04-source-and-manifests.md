# 04 — Source & manifests

## 4.1 Sync

```bash
repo init -u https://github.com/LineageOS/android.git -b <branch> --git-lfs --no-clone-bundle
repo sync -c -j$(nproc) --force-sync --no-tags --optimized-fetch --prune
```

Disk-saving options: `--depth=1` on `repo init` (shallow; fine for building, painful for
cherry-picking/bisecting AOSP), `--partial-clone --clone-filter=blob:limit=10M`.

## 4.2 Local manifest

`.repo/local_manifests/a50s.xml`:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<manifest>
  <remote name="me"  fetch="https://github.com/YOUR_USER" />
  <remote name="sis" fetch="https://github.com/SISTER_ORG" />

  <project path="device/samsung/a50s"                 name="android_device_samsung_a50s"                 remote="me"  revision="lineage-XX" />
  <project path="device/samsung/universal9611-common" name="android_device_samsung_universal9611-common" remote="sis" revision="lineage-XX" />
  <project path="kernel/samsung/universal9611"        name="android_kernel_samsung_universal9611"        remote="sis" revision="lineage-XX" />
  <project path="vendor/samsung/a50s"                 name="proprietary_vendor_samsung_a50s"             remote="me"  revision="lineage-XX" />
  <project path="vendor/samsung/universal9611-common" name="proprietary_vendor_samsung_universal9611-common" remote="sis" revision="lineage-XX" />

  <!-- LineageOS Samsung HALs (already in the default manifest? check .repo/manifests/snippets) -->
  <!-- <project path="hardware/samsung" name="LineageOS/android_hardware_samsung" remote="github" revision="lineage-XX" /> -->

  <!-- Replace an upstream repo with your fork (e.g. to carry a framework patch) -->
  <!-- <remove-project name="LineageOS/android_frameworks_base" />
       <project path="frameworks/base" name="android_frameworks_base" remote="me" revision="lineage-XX" /> -->
</manifest>
```

Rules of thumb:

- Never edit files inside synced upstream repos without a fork — `repo sync` will
  discard or conflict with them. Use `remove-project` + fork, or `repo start` a topic
  branch and rebase it after every sync.
- Avoid framework forks entirely if possible; device-side solutions (overlays, props,
  shims, blob fixups) survive upgrades far better.
- `lineage.dependencies` in your device tree (JSON list of `{repository, target_path,
  branch?, remote?}`) lets `breakfast`/`roomservice` fetch dependencies automatically.

## 4.3 Keeping forks current

```bash
cd device/samsung/universal9611-common
git remote add upstream https://github.com/SISTER_ORG/android_device_samsung_universal9611-common
git fetch upstream && git rebase upstream/lineage-XX
```

For your own patches on AOSP repos, keep them as a small series and track them in a
`patches/` folder or a script (`git am`) so you can re-apply on top of a fresh sync.

## 4.4 Bisecting regressions after a sync

```bash
repo forall -c 'git log --oneline --since="2 weeks ago" | head -5 | sed "s|^|$REPO_PATH: |"' | less
# then in the suspect project:
git bisect start HEAD <last_good_sha>
```

`repo manifest -r -o snapshot.xml` after every working build gives you an exact
reproducible state to go back to (`repo init -m` it, or `repo sync -m snapshot.xml`).
