# 11 — Subsystem bring-up

For each subsystem: what's involved, how to tell it's working, where it breaks.
Bring them up roughly in this order — later ones depend on earlier ones.

## 11.1 Display & graphics

- Pieces: kernel DRM/DECON driver + panel, `gralloc` (Exynos: stock gralloc/allocator
  HAL), `hwcomposer` (stock `hwcomposer.exynos9611.so` + composer service), Mali
  `libGLES_mali.so` (+ Vulkan), `ro.hardware.egl=mali`.
- Check: `dumpsys SurfaceFlinger` (composer version, display config, refresh rate),
  `dumpsys gfxinfo`, `adb shell cmd display`.
- Breaks: gralloc/mapper version mismatch with new framework (HIDL mapper@2/@3/@4 vs
  AIDL allocator) → surfaceflinger aborts; composer HAL version unsupported by the
  framework → needs framework matrix entry or a newer composer; tearing/flicker →
  `debug.sf.*` props from stock; wrong DPI → `ro.sf.lcd_density`.
- Brightness: lights HAL (`hardware/samsung` light service) writes
  `/sys/class/backlight/panel/brightness`; framework range via overlays (ch. 06.6). Samsung
  panels often expose a higher max (e.g. 365 for HBM) — map in the HAL, not the overlay.

## 11.2 Audio

- Pieces: stock `audio.primary.exynos9611.so` (Exynos "ABOX"), AOSP
  `android.hardware.audio.service`, `audio_policy_configuration.xml`,
  `mixer_paths*.xml` / Samsung audio routing in vendor, speaker amp firmware
  (e.g. TFA/Cirrus/Maxim — check `ven/firmware`), `audio_effects.xml`.
- Check: `dumpsys media.audio_flinger`, `dumpsys media.audio_policy`,
  `tinymix` (build `m tinymix`) to read mixer controls while playing.
- Breaks: audio HAL version vs framework (`android.hardware.audio@6.0` vs 7.x — newer
  Android still accepts older versions for some releases, check matrix); HAL expects
  Samsung system audio service props (`ro.vendor.config.audio.*`); amp firmware not
  loaded (dmesg); in-call audio depends on RIL (11.3) and the HAL's voice call path —
  Samsung HALs often expect the `vendor.samsung.hardware.radio` / `secril` to set call state.
- Approach used upstream for Samsung: use the stock HAL and fix it via props and
  `audio_policy_configuration.xml`; or the open-source `hardware/samsung` audio HAL
  where the SoC is supported.

## 11.3 RIL (calls, SMS, data) and IMS

- Pieces: `cbd` (modem boot daemon, loads CP firmware from `/dev/block/by-name/radio`),
  `rild` with `libsec-ril.so` (+ dual-SIM `libsec-ril-dsds.so`), radio HAL
  (`android.hardware.radio@1.x` from vendor, and Samsung's `vendor.samsung.hardware.radio`),
  `/efs` access (IMEI, NV data), `ro.vendor.multisim.simslotcount`,
  `persist.radio.multisim.config=dsds`.
- Check: `adb logcat -b radio`, `dumpsys telephony.registry`, `*#06#` shows IMEI,
  `service call iphonesubinfo 1`.
- Breaks: `cbd` fails → modem never boots (dmesg: modem/cp crash); IMEI 0/empty → `/efs`
  labels/mounts or permissions; no signal but IMEI ok → radio HAL version / framework
  mismatch, missing `libsec-ril` deps (blob_fixup), wrong `ro.telephony.default_network`;
  calls ok but no audio → audio HAL voice path. Samsung frameworks expect Samsung
  RIL Java extensions; LineageOS handles Samsung RIL quirks with `SamsungRIL`-style
  classes on older branches — on newer ones the radio HAL path is standard.
- **IMS / VoLTE / VoWiFi** on Exynos Samsung requires Samsung's IMS stack (system-side
  `imsservice` APKs + vendor parts) and is usually **not** achievable on custom ROMs;
  plan for 2G/3G fallback or document it as a known limitation (some regions no
  longer have 2G/3G — then calls are effectively broken).

## 11.4 Wi-Fi & hotspot

- Exynos 9611 devices use either Samsung SLSI or Broadcom (bcmdhd) Wi-Fi — check the
  kernel (`drivers/net/wireless/scsc` vs `bcmdhd`) and `ven/etc/wifi`.
- Pieces: driver + firmware/NVRAM (`ven/etc/wifi/`), `macloader` (sets MAC from
  `/efs/wifi/.mac.info`), `wpa_supplicant` built from source with the right driver flags
  (ch. 06.2), `android.hardware.wifi` HAL (AOSP default + legacy HAL `libwifi-hal`
  built for the chip or stock), `WIFI_HIDL_FEATURE_DUAL_INTERFACE`.
- Check: `dumpsys wifi`, `cmd wifi status`, `dmesg | grep -i wlan`, `ip link`.
- Breaks: firmware path wrong (driver logs), MAC is random/zero (macloader/efs),
  hotspot fails (softAP interface creation: `wlan1`/`swlan0` name props, HAL combos).

## 11.5 Bluetooth

- Pieces: kernel BT driver, firmware/patchram, `android.hardware.bluetooth` HAL (stock
  or `hardware/samsung`/libbt-vendor for Broadcom), `bdroid_buildcfg.h`
  (`BOARD_BLUETOOTH_BDROID_BUILDCFG_INCLUDE_DIR`), BT address from `/efs/bluetooth/bt_addr`.
- Check: `dumpsys bluetooth_manager`, btsnoop log (Developer options) + Wireshark.
- Breaks: firmware not loaded, address wrong, A2DP offload props
  (`persist.bluetooth.a2dp_offload.disabled=true` is the usual stopgap).

## 11.6 Camera

- Pieces: stock camera provider (`android.hardware.camera.provider@2.x-service`),
  `libexynoscamera3.so` and friends, sensor tuning/calibration from `/efs` or
  `/vendor/etc/camera` / `/mnt/vendor/persist`, `media_codecs*.xml`, Exynos ISP firmware.
- Check: `dumpsys media.camera`, open AOSP Camera2 / Aperture, then GCam.
- Breaks: provider can't start (missing libs → blob_fixup/shims; Samsung camera libs
  depend on many `libsec*`/`libsem*` system libs); works in one app only; no video
  recording (codecs: `media_codecs_*.xml`, OMX vs Codec2 — Exynos stock uses OMX on
  Android 11 vendors; newer Android still supports OMX but check). Aux/ultrawide cameras
  require `vendor.camera.aux.packagelist`-style props or app support.
- Expect camera to be the weakest part: Samsung's camera quality comes largely from its
  closed system-side camera app/libs which you don't ship.

## 11.7 Fingerprint (A50s: under-display optical)

- Pieces: stock `vendor.samsung.hardware.biometrics.fingerprint@x.y` service +
  `libbauthtzcommon`/TA in TEE; a wrapper that exposes AOSP
  `android.hardware.biometrics.fingerprint` (LineageOS `hardware/samsung` contains one —
  read its source to see which stock service/library it talks to and which props/paths
  it needs); UDFPS integration.
- UDFPS: framework overlay `config_udfps_sensor_props` (centre x, y, radius in px),
  the SystemUI UDFPS overlay, illumination (the sensor needs the area lit at high
  brightness: Samsung "mask brightness"/HBM via sysfs or a touch/panel command
  `fod_enable`/`mask_brightness` under `/sys/class/sec/tsp/cmd`), and touch events
  for finger-down/up (`vendor.lineage.biometrics.fingerprint.inscreen` on older
  branches, AIDL UDFPS handler `onPointerDown/onPointerUp` on newer).
- Check: enroll works, unlock works with screen off (AOD/ "screen-off FOD" is a
  separate feature), no green/white flash issues.
- Breaks: TEE TA refuses (wrong firmware version vs blobs — keep stock firmware matched),
  SELinux on `/dev/esfp0`-style nodes, wrong coordinates (measure with
  `adb shell getevent -l` touching the icon).

## 11.8 Sensors

- Pieces: stock sensors HAL (`android.hardware.sensors@1.0/2.0`), Samsung sensorhub
  (SSP) firmware, `/efs/FactoryApp` calibration.
- Check: `dumpsys sensorservice`, a sensor test app; proximity during calls,
  auto-brightness light sensor.
- Breaks: proximity not waking/turning off screen → wrong sensor type mapping or
  missing `config_` overlay; auto-brightness weird → overlay lux/backlight arrays.

## 11.9 NFC

- Samsung uses its own SEC NFC chip on some models (others NXP). Check the kernel
  driver/`/dev/sec-nfc` or `/dev/pn5xx`. Use the matching AOSP/Lineage NFC stack
  (`hardware/samsung/nfc` for SEC, `vendor/nxp` for NXP), config files from stock
  (`libnfc-sec-vendor.conf` / `libnfc-nci.conf`).
- Check: `dumpsys nfc`, read a tag, Google Wallet (needs Play Integrity — out of scope).

## 11.10 GNSS

- Pieces: stock Broadcom-based GNSS HAL + `gpsd`, `gps.xml`/`gps.conf` in vendor, `/data/vendor/gps` dir with correct owner.
- Check: GPSTest app — TTFF, satellite count, AGPS (SUPL) working.
- Breaks: data dir missing (create in `.rc` with right owner/SELinux), SUPL certs,
  `gps.xml` paths pointing to Samsung locations.

## 11.11 Power, thermal, deep sleep, charging

- Power HAL: `hardware/samsung` power-libperfmgr or AOSP `libperfmgr` with a
  `powerhint.json` tuned from stock CPU governor/boost settings
  (`/sys/devices/system/cpu/cpufreq/*`, Exynos `ems`/`schedutil` tunables).
- Health HAL: battery stats from `/sys/class/power_supply/battery`; Samsung-specific
  props for capacity/health; fast-charge indication.
- Off-mode charging: stock `lpm` vs AOSP `charger` — `BOARD_CHARGER_ENABLE_SUSPEND`,
  `charger` res images, `init.recovery.*`/`androidboot.mode=charger` handling in `.rc`.
- Deep sleep check (overnight):
  ```bash
  adb shell dumpsys batterystats --reset
  # unplug 8 h, then:
  adb shell dumpsys batterystats | grep -A20 "Kernel Wake lock"
  adb shell cat /sys/kernel/debug/wakeup_sources | sort -k6 -n -r | head   # needs debugfs
  adb shell cat /sys/power/suspend_stats    # or /d/suspend_stats
  ```
  Usual culprits: a crash-looping HAL holding a wakelock, `rild`/`cbd` misconfig,
  sensors HAL with continuous sensors, Wi-Fi driver wakelocks.

## 11.12 Works-matrix (fill in for release notes)

| Feature | Status | Notes |
|---|---|---|
| Boot / encryption (FBE) | | |
| Display / brightness / auto-brightness | | |
| Touch / gestures / double-tap-to-wake | | |
| Audio (speaker, earpiece, mic, headset, BT) | | |
| Calls / SMS / mobile data / dual SIM | | |
| VoLTE / VoWiFi | | |
| Wi-Fi / hotspot | | |
| Bluetooth | | |
| Camera (rear main/wide/depth, front, video) | | |
| Fingerprint (UDFPS) | | |
| Sensors / proximity | | |
| NFC | | |
| GPS | | |
| Charging / off-mode charging | | |
| Deep sleep | | |
| SELinux enforcing | | |
