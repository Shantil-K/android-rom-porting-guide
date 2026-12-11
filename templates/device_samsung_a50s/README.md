# Skeleton device tree (educational)

This is **not** a working tree. It shows the minimum structure and the purpose of each
setting, so you can recognise them in real trees. Copy it to
`device/samsung/a50s/` only as a starting point and fill in real values from your
phone, your firmware and a working sister-device tree.

Every `TODO` marks a value you must find yourself — each one has a comment saying where.

```
AndroidProducts.mk       → lunch targets
lineage_a50s.mk          → product definition
device.mk                → what to include
BoardConfig.mk           → how to build it
proprietary-files.txt    → blobs to extract from stock
extract-files.sh         → copy from a real tree (it uses LineageOS's extract_utils)
setup-makefiles.sh       → copy from a real tree
```
