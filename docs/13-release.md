# 13 — Release: signing & OTA

## 13.1 Never ship test-keys

Builds signed with AOSP test keys let any app signed with the public test keys get
platform privileges. Generate your own keys once and keep them offline:

```bash
subject='/C=XX/ST=State/L=City/O=YourName/OU=ROM/CN=YourName'
mkdir -p ~/.android-certs
for k in bluetooth cyngn-app media networkstack nfc platform releasekey sdk_sandbox \
         shared testcert testkey verity; do
  ./development/tools/make_key ~/.android-certs/$k "$subject"
done
# APEX keys too, if your branch's signing guide lists them (see the LineageOS wiki "Signing builds")
```

The authoritative list of keys and APEX keys per branch is in the LineageOS wiki
*Signing builds* page — follow it for your branch.

## 13.2 Signed build

Classic flow:

```bash
m target-files-package otatools
sign_target_files_apks -o -d ~/.android-certs \
    $OUT/obj/PACKAGING/target_files_intermediates/*-target_files*.zip \
    signed-target_files.zip
ota_from_target_files -k ~/.android-certs/releasekey \
    --block --backup=true \
    signed-target_files.zip \
    lineage-XX-$(date +%Y%m%d)-UNOFFICIAL-a50s-signed.zip
```

Inline-signing alternative used by many maintainers: put keys in `vendor/lineage-priv/keys`
with a `keys.mk` setting `PRODUCT_DEFAULT_DEV_CERTIFICATE` and `PRODUCT_EXTRA_RECOVERY_KEYS`,
then `m bacon` produces release-signed builds directly. Check your branch's docs.

Switching keys between builds requires a clean flash (or a migration build); decide
before your first public release.

## 13.3 Incremental OTAs and the updater

- Incrementals: `ota_from_target_files -i previous-signed-target_files.zip …` — keep
  every released signed target-files zip.
- Lineage Updater reads a JSON from `lineage.updater.uri`
  (`PRODUCT_SYSTEM_DEFAULT_PROPERTIES += lineage.updater.uri=https://…/{device}.json`):
  ```json
  {"response":[{"datetime":1765411200,"filename":"lineage-XX-…-a50s-signed.zip",
    "id":"<sha256>","romtype":"UNOFFICIAL","size":123456789,
    "url":"https://…/lineage-XX-…-a50s-signed.zip","version":"XX"}]}
  ```

## 13.4 Before publishing

- SELinux enforcing, no `SELINUX_IGNORE_NEVERALLOWS`, no permissive cmdline.
- `ro.adb.secure=1` (remove bring-up props), `user` or `userdebug` decided deliberately.
- Encryption on (FBE + metadata if stock had it).
- Full works-matrix + overnight deep-sleep test.
- Required stock firmware version and bootloader bit stated in the release notes.
- **GPL**: publish the exact kernel source (and defconfig) for every kernel binary you
  distribute. Publish device/common/vendor trees as well — it's expected in the
  community and lets others help.
- Don't redistribute Samsung-proprietary apps/firmware beyond the blobs needed for
  hardware to function; never include Google apps in the ROM zip.
