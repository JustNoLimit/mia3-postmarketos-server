# Roadmap

## Phase 1 — skeleton and tracking (current)

- [x] working device on Nura edge
- [x] Docker + nftables integration
- [x] OpenClaw migration
- [ ] add Nura pmaports as submodule/fork at a pinned commit
- [ ] turn DTS patches into `patches/` + apply script
- [ ] package out-of-tree modules as `mia3-modules`
- [ ] package userland as `mia3-server`
- [ ] build script (pmbootstrap in container)
- [ ] release artifact + flash script

## Phase 2 — upstream and automation

- [ ] send generic DTS patches upstream (WCN3990, CDSP, MPSS)
- [x] 5 GHz: `ath` regdomain override (patch 0004), verified on channel 100
- [ ] CI: shellcheck, build, image checksum
- [ ] signed releases, test matrix in CI where possible
- [ ] dashboard auth / reverse proxy
- [ ] automatic OpenClaw backups

## Phase 3 — optional

- [ ] clean-room userland rewrite with a permissive license
- [ ] web flasher hardening
- [ ] Ethernet-first network configuration
- [x] move AdGuard / WireGuard / RustDesk from the Pi 3
