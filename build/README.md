# Build

## Requirements

- Linux environment (WSL2 or a Linux host); Docker Desktop is not enough for pmbootstrap
  because it needs loop devices and privileged operations
- ~6 GB RAM and ~20 GB disk for an image build
- `pmbootstrap` (pipx or git)

## pmbootstrap

```sh
pmbootstrap init
# vendor: xiaomi
# device: laurel
# UI: console (server) or phosh/sway for desktop testing
# init system: systemd
pmbootstrap install
pmbootstrap flasher flash_kernel
pmbootstrap flasher flash_rootfs
```

The device port lives in `pmaports/device/testing/device-xiaomi-laurel`.

## Reproducible image

- Pin the pmaports commit and the kernel tag in `build/versions.env`.
- Apply `patches/*.patch` to the kernel checkout before building.
- Build `mia3-modules` and `mia3-server` as pmaports packages.
- Produce `boot.img`, `rootfs.img`, `vbmeta.img` and a `flash.sh` like the author's release.

## Notes

- Do not build on the phone: image builds need more RAM than the device has.
- The bootloader cannot `fastboot boot`; always flash `boot_b` and reboot.
- Keep stock Android on slot a for rollback.
