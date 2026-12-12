# Out-of-tree kernel modules

All modules are **GPL-2.0**. They must be rebuilt on every kernel bump.

| Module | Purpose |
|---|---|
| `mia3_qg` | fuel gauge / battery reporting |
| `pmi632_chg` | PMI632 charger control (charge limit) |
| `mia3_adsp` | ADSP audio routing |
| `mia3_dtbo` | DTBO overlay loading for the device |
| `spdif_transmitter` | S/PDIF audio |
| `mia3_tsens` | thermal sensors |

## Build

Against the exact kernel the device runs (`linux-nura-qcom-sm61x5`):

```sh
make -C "$KERNEL_BUILD_DIR" M="$PWD/modules" modules
```

## Packaging

Package as `mia3-modules` in pmaports, with `depends="linux-nura-qcom-sm61x5"` and an
install script that runs `depmod`. Do not build them inside the phone (4 GB RAM); build in
the same container/WSL environment as the kernel.
