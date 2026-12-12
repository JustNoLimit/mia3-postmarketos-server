# Test matrix

Run after every kernel, device-package or overlay change.

## Boot

- [ ] cold boot to dashboard, no manual intervention
- [ ] reboot with USB-C hub + Ethernet attached
- [ ] rollback slot still boots stock Android (`set_active a`)

## Network

- [ ] Wi-Fi connects after reboot; IP stable (DHCP reservation or manual)
- [ ] 5 GHz scan (known issue: board file; see `patches/README.md`)
- [ ] Ethernet link up, DHCP, throughput (`iperf3`)
- [ ] failover: unplug Ethernet, Wi-Fi takes over (and back)

## Docker

- [ ] `docker ps` works as `user` after fresh login
- [ ] container has outbound internet (`fetch https://api.telegram.org`)
- [ ] container survives reboot (`restart: unless-stopped`)
- [ ] healthcheck reaches `healthy`

## OpenClaw

- [ ] `/healthz` returns `{"ok":true,"status":"live"}`
- [ ] Control UI loads over LAN and accepts the token
- [ ] Telegram channels connect (`openclaw channels status`)
- [ ] send/receive a message on each bot
- [ ] backup/restore round-trip

## Power / thermal

- [ ] charge limit holds ~50%
- [ ] idle temperature < 45 °C
- [ ] sustained load does not trigger thermal-guard
