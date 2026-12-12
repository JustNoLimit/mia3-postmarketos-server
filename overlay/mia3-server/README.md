# mia3-server overlay

Server userland packaged as a pmaports package (or an overlay installed on top of the image).

## Contents

```
nftables/55_docker.nft        Docker bridge forwarding for Nura's forward chain
systemd/ath-regd-fix.service  reload ath10k from rootfs after the initramfs copy
scripts/ath-regd-fix.sh       GR-regdomain reload helper
dashboard/                    dashboard patches/config (from the author, attributed)
charge/                       charge-limit configuration
thermal/                      thermal-guard configuration
```

## Packaging plan

- `mia3-server` depends on `docker`, `docker-cli-compose`, `tar`, `iw`.
- Install the nftables snippet into `/etc/nftables.d/`.
- Enable Docker, keep `chargectl` and `thermal-guard` from the device package.
- Dashboard stays opt-in on Wi-Fi; document that it has no auth.
- Do not bundle firmware or OpenClaw state.

## nftables note

`55_docker.nft` is loaded before Docker starts (nftables.service runs before network-pre).
Do **not** reload nftables while Docker is running: `nftables.service` flushes the whole
ruleset, including iptables-nft tables owned by Docker. Reboot or re-create Docker rules
instead.
