# 3. Unlock the bootloader and install a custom recovery

> These steps are **Samsung-specific**. Other brands (Xiaomi, OnePlus, Motorola, Pixel)
> use `fastboot flashing unlock` and the vendor's own procedure — check your device page
> on the LineageOS wiki or XDA.

## 3.1 Unlock the bootloader (Samsung)

1. Back up everything. Unlocking **wipes the phone** and **permanently trips Knox**.
2. Connect to Wi-Fi, sign in, update to the latest firmware, and let the phone sit
   online. On many Samsungs the **OEM unlocking** toggle only appears after the phone
   has been online for a while (KnoxGuard/RMM "prenormal" state can take up to 7 days).
3. Developer options → enable **OEM unlocking**.
4. Power off. Hold **Volume Up + Volume Down** and plug in the USB cable (connected to a
   PC) → warning screen.
5. **Long-press Volume Up** → "Unlock bootloader?" → confirm with Volume Up.
   The phone wipes and reboots.
6. Set up the phone again (skip accounts), re-enable Developer options and check that
   **OEM unlocking** is still on and greyed out ("Bootloader is already unlocked").

## 3.2 Flash a custom recovery

Samsung verifies `recovery` with **vbmeta**. You must flash a recovery *and* a
`vbmeta` with verification disabled in the same session, or the phone will refuse to boot
("Only official released binaries are allowed").

1. Get a TWRP / LineageOS / OrangeFox recovery built **for your exact model** (XDA thread
   or the maintainer's GitHub releases). For Odin it must be a `.tar` (or `.tar.md5`).
2. Get or make a disabled `vbmeta`. Many recovery releases bundle one. To make one
   yourself (from AOSP's `avbtool`):
   ```bash
   avbtool make_vbmeta_image --flags 3 --padding_size 4096 --output vbmeta.img
   tar -cvf vbmeta.tar vbmeta.img
   ```
3. Boot into Download mode (power off → Vol Up + Vol Down + USB).
4. Flash:
   - **Odin (Windows):** untick *Auto Reboot*. Put the recovery `.tar` in **AP**
     (and vbmeta in **USERDATA** or combine both into one tar in AP — follow the recovery
     maintainer's instructions). Click Start.
   - **Heimdall (Linux):**
     ```bash
     heimdall flash --RECOVERY recovery.img --VBMETA vbmeta.img --no-reboot
     ```
5. **Immediately** boot to recovery: hold **Vol Down + Power** until the screen goes off,
   then instantly switch to **Vol Up + Power** (keep the USB cable connected if needed).
   If stock Android boots first, it will overwrite your custom recovery.
6. In TWRP: Wipe → **Format Data** (type `yes`) to remove encryption, then flash any
   "multidisabler"/"no-verity" zip the maintainer asks for.

## 3.3 Make a full backup

In TWRP: Backup → select `boot`, `recovery`, `efs`, `sec_efs`, (and system/vendor if
offered) → copy the backup to your PC. **EFS holds your IMEI** — losing it means no
mobile network.

## 3.4 How to go back to stock

Flash the stock firmware with Odin: BL → BL, AP → AP, CP → CP, **CSC** (full wipe) or
**HOME_CSC** (keep data) → CSC. Every port you ever brick can be fixed this way as long
as download mode works.
