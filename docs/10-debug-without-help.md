# 10. Solving problems on your own

You asked for a path that doesn't depend on AI or someone holding your hand. These are
the habits ROM developers actually use.

## 10.1 The source code is the documentation

The full Android source is on your disk. When you don't understand a variable, a build
error, or a log message, **search for it**:

```bash
cd ~/android/lineage
grep -rn "BOARD_SUPER_PARTITION_SIZE" build/ device/ --include=*.mk | head
grep -rn "Failed to load HAL" frameworks/ hardware/ | head
```

Faster alternative: https://cs.android.com (Google's code search for AOSP — click
through definitions and history).

## 10.2 Learn from other device trees

Pick 2–3 **official** LineageOS devices with the same SoC vendor (other Exynos
Samsungs, e.g. trees under https://github.com/LineageOS?q=samsung) and read them side by
side with yours. When you need to solve "fingerprint doesn't work", see how they did it:

```bash
git log --oneline --grep="fingerprint" -i     # inside a tree's git history
```

Commit messages are mini-tutorials. `git log -p <file>` shows why every line exists.

## 10.3 Read logs systematically

1. Save the full log to a file.
2. Search for `FATAL`, `F DEBUG`, `crash`, `died`, `not found`, `avc: denied`.
3. Find the **first** failure in time; later errors are usually consequences.
4. Copy the exact error text and search it on cs.android.com, GitHub, and XDA.

## 10.4 Ask humans well

If you're truly stuck, forums and Telegram/Matrix groups for your SoC are where porters
help each other. Good questions get answers:

- device, ROM, branch, links to your trees
- what you changed last
- full logs uploaded (pastebin/dpaste), not screenshots
- what you already tried

## 10.5 Official references (read these, in this order)

1. LineageOS build guide for any official device — the canonical step list.
2. https://source.android.com/docs/setup — download & build
3. https://source.android.com/docs/core/architecture — HALs, Treble, VINTF, partitions
4. https://source.android.com/docs/security/features/selinux — SELinux
5. https://source.android.com/docs/core/architecture/bootloader — boot images, AVB
6. https://source.android.com/docs/core/architecture/kernel — kernel requirements
