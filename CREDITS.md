# Credits

This project stands on the work of others. Keep these notices when redistributing.

## Device port, kernel, userland

- **philipplinux** — Mi A3 postmarketOS/Nura port, release images, dashboard, charge/thermal
  helpers, web flasher, kernel modules. XDA thread and `philipplinux/mia3-postmarketos`.
  Userland is licensed under **PolyForm Noncommercial 1.0.0**; the unmodified reference tree
  lives in `vendor/philipplinux/` (commit `d8ccf17`) with that license and attribution.
- **Barnabás Czémán (barni2000)** — `sm61x5-mainline` kernel tree
  (`codeberg.org/sm61x5-mainline/linux`), MSM8953/SM6125 mainline work.
- **Nura / postmarketOS** — distribution, pmaports, device porting framework, systemd image.
- **Alpine Linux** — base userland, musl, packages.
- **OpenClaw** — agent gateway used on the server.

## Hardware documentation and drivers

- Qualcomm / Xiaomi for the SM6125 platform and Mi A3 hardware.
- Linux kernel contributors for `ath10k`, `qcom` SoC, `pmi632` charger, `qcom-smb5` and
  related subsystems.
- The `focaltech` and touchscreen maintainers.

## Firmware

Wi-Fi, ADSP, CDSP, modem and GPU firmware are proprietary. They are **not** part of this
repository. `extract-firmware.sh` (from the device package) pulls them from the user's own
stock partitions.
