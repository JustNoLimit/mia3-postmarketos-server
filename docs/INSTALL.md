# Install

## 1. Flash the device

Prerequisites: unlocked bootloader, platform-tools, phone in fastboot mode.

```sh
# release layout: boot.img rootfs.img vbmeta.img flash.sh
sh flash.sh
```

The script flashes slot **b** and leaves stock Android on slot **a**:

```
flash vbmeta_b
erase dtbo_b
flash userdata rootfs.img
flash boot_b
set_active b
reboot
```

Rollback: `fastboot set_active a && fastboot reboot` (userdata is wiped).

`fastboot boot` does not work on this bootloader.

## 2. First boot

- Default login: `user` / `changeme` — change it immediately.
- Connect Wi-Fi from the phone UI (Network page) or `nmcli`.
- SSH: `ssh user@<phone-ip>` (mDNS: `mia3.local`).

## 3. Base packages

```sh
sudo apk add docker docker-cli-compose tar iw
sudo usermod -aG docker user
# group changes need a new login or reboot for the user manager
```

## 4. Docker / nftables

Nura's `inet filter` forward chain drops Docker bridge traffic. Install the overlay rule:

```sh
sudo cp overlay/mia3-server/nftables/55_docker.nft /etc/nftables.d/
```

It takes effect on boot (nftables loads before Docker). To apply without reboot, append the
two rules manually with `nft add rule ...` instead of reloading nftables while Docker runs.

## 5. Dashboard

`mia3-dashboard` listens on `:8090`. It only serves interfaces enabled in
`/var/lib/mia3-dashboard/listen.json`:

```json
{"wifi": true, "usb": true, "tailscale": false}
```

There is no authentication. Keep it on a trusted LAN or put a reverse proxy in front.

## 6. Power / thermals

- `chargectl.service` holds the battery around 50%.
- `thermal-guard.service` powers off on sustained overheating.
- Wi-Fi power save should be off for a server:
  `nmcli connection modify <con> wifi.powersave 2`
