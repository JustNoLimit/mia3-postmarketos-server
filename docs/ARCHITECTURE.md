# Architecture

## Layers

```
Nura edge (Alpine/musl/systemd)
  ├── linux-nura-qcom-sm61x5 (7.2.x)        upstream kernel + DTS patches
  ├── device-xiaomi-laurel                   upstream device package
  ├── firmware-xiaomi-laurel-*               extracted locally, never committed
  ├── mia3-server (this overlay)             userland, nftables, units, dashboard
  └── Docker
        └── openclaw                          agent gateway (pinned image)
```

## Why an overlay instead of a full fork

- Nura and sm61x5-mainline move; pinning a vendor snapshot goes stale.
- Only the delta needs maintenance: DTS patches, out-of-tree modules, server userland.
- Upstreamable pieces (generic DTS, device fixes) should go to pmaports/kernel instead of
  living here forever.

## OpenClaw deployment

- State lives on the host at `/home/user/.openclaw` (2+ GB).
- It is bind-mounted to `/home/user/.openclaw` in the container so absolute paths from the
  original Pi installation stay valid.
- `HOME=/home/user` makes OpenClaw resolve the same state path.
- The container runs as uid/gid 1000 (`node`), so the host directory must be owned by 1000.
- Gateway binds `lan` on port `18789`; auth is token-based.
- Control UI origins must include the LAN URL, e.g. `http://192.168.1.87:18789`.

## Network

- Docker uses the default bridge; NAT is provided by iptables/nftables.
- Nura's forward chain must accept `br-*` (see `overlay/mia3-server/nftables/55_docker.nft`).
- USB tethering (`usb0`, 172.16.42.1) and Wi-Fi coexist; Ethernet will be preferred when the
  hub arrives.

## Power

- The phone is a 24/7 server on battery; `chargectl` keeps it near 50% to reduce wear.
- Thermal zones are exposed by the kernel; `thermal-guard` is the last-resort shutdown.
