# Upstream vs. this fork

Checked against Nura pmaports `main` at `fa1fa51` (2026-11-25).

## Already upstream

| Item | Location |
|---|---|
| Device package | `device/testing/device-xiaomi-laurel` |
| Kernel package | `device/testing/linux-nura-qcom-sm61x5` (7.2.3) |
| Kernel source | `codeberg.org/sm61x5-mainline/linux` tag `v7.2.3-r0` |
| DTB name | `qcom/sm6125-xiaomi-laurel-sprout` |
| Flash method | fastboot, boot.img generation, sparse rootfs |

The upstream device package is minimal: it depends on the kernel and
`postmarketos-base`, and installs only `deviceinfo` + `modules-initfs`.

## Delta this fork has to carry

| Item | Why it is not upstream | Planned home |
|---|---|---|
| `firmware-xiaomi-laurel-*` | proprietary blobs, extraction only | `pmaports` package, no blobs |
| `mia3_qg`, `pmi632_chg`, `mia3_adsp`, `mia3_dtbo`, `spdif_transmitter`, `mia3_tsens` | out-of-tree, author-specific | `mia3-modules` |
| 3 DTS patches (WCN3990, CDSP, MPSS) | not accepted/cleaned yet | `patches/` then upstream MR |
| `k7.dtb` extras (cpufreq, BT, IR) | raw phandles, not a source file | regenerate from DTS |
| Server userland (dashboard, charge limit, thermal guard, audio, shell, sway) | author's PolyForm work | `mia3-server` overlay with attribution |
| Docker/nftables integration | generic server concern | `mia3-server` |
| Build/flash scripts, web flasher | packaging | `build/`, `scripts/` |

## Consequence

Most of the fork is **packaging and small kernel deltas**, not a new OS port.
That keeps rebases cheap: follow Nura pmaports + sm61x5-mainline, re-apply the
patch set, rebuild modules, rebuild `mia3-server`.
