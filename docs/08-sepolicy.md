# 08 — SELinux

## 8.1 Bring-up order

1. Kernel without `ALWAYS_ENFORCE` (ch. 05.3), `androidboot.selinux=permissive` on the
   cmdline. Verify with `getenforce`.
2. If policy doesn't even compile/load, temporarily: `SELINUX_IGNORE_NEVERALLOWS := true`
   (BoardConfig; bring-up only, the build warns and it must be gone before release).
3. Get the device functionally working permissive.
4. Collect denials, write policy, repeat until none — then enforcing.

## 8.2 Collecting denials

```bash
adb shell dmesg | grep 'avc: '            > avc.txt
adb logcat -b all -d | grep 'avc: '      >> avc.txt
# exercise every feature: calls, camera, FP enroll, BT pair, hotspot, NFC, charging, reboot…
```

Permissive mode only logs the **first** denial per (scontext, tcontext, class, perm) per
boot — so reboot and re-exercise after each batch of fixes.

## 8.3 Writing policy

`audit2allow` gives a starting point, not policy:

```bash
audit2allow -p out/target/product/a50s/root/sepolicy -i avc.txt    # or vendor/etc/selinux/precompiled_sepolicy
```

What to actually do for each denial:

| Denial pattern | Correct fix |
|---|---|
| `scontext=u:r:hal_foo_default` on `tcontext=u:object_r:sysfs:s0` | Label the specific sysfs node: `genfs_contexts` → `genfscon sysfs /devices/platform/…/foo u:object_r:sysfs_foo:s0`, type `sysfs_foo` in `file.te`, then allow on that type |
| `tcontext=u:object_r:vendor_file` executing a service | Label the binary in `file_contexts`: `/vendor/bin/hw/foo-service u:object_r:hal_foo_default_exec:s0` and define a domain with `init_daemon_domain(hal_foo_default)` |
| Service started by init runs in `u:r:init` or `vendor_init` | Missing exec label → the service never transitions to its domain |
| `property_service` / `set` denied | `property_contexts` entry with a vendor prop type, `set_prop(domain, type)` |
| `hwservice_manager { add }` / `service_manager { add }` | `hwservice_contexts`/`service_contexts` entry + `hal_server_domain(hal_foo_default, hal_foo)` |
| `/dev/foo` denied | `file_contexts` for the device node (`u:object_r:foo_device:s0`) + type in `device.te` |
| `/efs` or `/mnt/vendor/efs` | Samsung efs types — check how official Lineage Samsung trees label them |

Never "fix" by allowing on generic types (`sysfs`, `vendor_file`, `device`, `default_prop`)
— that's what hits neverallows and leaks access.

## 8.4 Layout

```
sepolicy/vendor/
  file.te  device.te  property.te  hwservice.te  service.te
  file_contexts  genfs_contexts  property_contexts  hwservice_contexts  service_contexts
  hal_<name>_default.te   one per HAL domain
  <daemon>.te             one per vendor daemon (rild, cbd, macloader, gpsd, …)
sepolicy/private/         system_ext private policy (for things in /system that need it)
```

Reuse: `device/lineage/sepolicy/exynos`, `hardware/samsung/sepolicy` (paths vary per
branch) and the common tree of an official Exynos Samsung device. Most Exynos daemons
(`cbd`, `rild`, `macloader`, `gpsd`, `tlc_server`/mobicore, `sec-nfc`) already have
domains you can include.

## 8.5 Vendor-policy compatibility (prebuilt vendor)

With the stock vendor policy (level-2 strategy) the platform must provide a mapping file
for the vendor's policy version (`/vendor/etc/selinux/plat_sepolicy_vers.txt`, e.g.
`30.0`). AOSP keeps mapping files (`system/sepolicy/private/compat/30.0/`) for a number
of releases; if yours is gone, SELinux fails to compile at boot (`init: … secilc failed`)
→ you must build vendor policy from source.

Samsung's stock vendor policy also references Samsung system types. Symptoms:
`Failed to resolve typeattributeset statement` at boot in `dmesg`. Fix by providing
those types in your system_ext policy or by moving to your own vendor policy.

## 8.6 Checks before release

```bash
adb shell getenforce                       # Enforcing
adb shell dmesg | grep -c 'avc: denied'    # ~0 after full feature test
grep -rn SELINUX_IGNORE_NEVERALLOWS device/ # gone
grep -n selinux=permissive device/samsung/*/BoardConfig*.mk   # gone
```
