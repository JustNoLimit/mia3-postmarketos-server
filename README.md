# mia3-nura

Fork of the Xiaomi Mi A3 (`laurel_sprout`) Linux port, tracking **Nura edge** and
**sm61x5-mainline** instead of a pinned vendor snapshot.

The goal is a small, maintainable overlay on top of upstream:

- device/kernel changes that are not upstream yet (DTS patches, out-of-tree modules)
- a server userland (dashboard, charge limit, thermal guard, Docker/nftables integration)
- reproducible build + flash tooling
- no vendor firmware in the repository

## Status

| Phase | Scope | State |
|---|---|---|
| 0 | Author release installed, device stable | done |
| 1 | Repo skeleton, Nura pmaports tracking, overlay packaging | in progress |
| 2 | Upstream generic patches, CI, release artifacts | planned |
| 3 | Optional clean-room userland rewrite | later |

## Hardware

- Xiaomi Mi A3, 4 GB RAM / 64 GB, USB 2.0
- WCN3990 Wi-Fi: 2.4 GHz works; 5 GHz channels 100-140 fixed by the `ath` regdomain patch
  (`patches/0004`, see [docs/5GHZ.md](docs/5GHZ.md))
- charge limit holds the battery around 50% while plugged in

## Layout

```
pmaports/                  Nura pmaports submodule (pinned; upstream device port)
vendor/philipplinux/       reference implementation (PolyForm Noncommercial, attributed)
overlay/mia3-server/       server userland + nftables + systemd units
patches/                   DTS patches and board-file work
modules/                   out-of-tree kernel modules (GPL-2.0)
build/                     pmbootstrap config, container build helpers
deploy/services/           AdGuard + WireGuard + RustDesk Compose deployment
docs/                      install, architecture, testing, migration notes
scripts/                   backup/restore helpers
```

## Quick start

See [docs/INSTALL.md](docs/INSTALL.md). What upstream already
provides vs. what this fork carries is in [docs/UPSTREAM-DELTA.md](docs/UPSTREAM-DELTA.md);
pmaports tracking is in [docs/PMAPORTS.md](docs/PMAPORTS.md); the upstream bump and release
loop is in [docs/FORK-WORKFLOW.md](docs/FORK-WORKFLOW.md). CI and the manual kernel build are
documented in [docs/CI.md](docs/CI.md). The dashboard battery estimate and its
2026-11-26 fix are in [docs/DASHBOARD-BATTERY.md](docs/DASHBOARD-BATTERY.md); the
boot-slot recovery from the same day is in
[docs/INCIDENT-2026-11-26.md](docs/INCIDENT-2026-11-26.md). The AMOLED-friendly local
display (blank by default, power-button cycle, 50 % brightness) is documented in
[docs/DISPLAY.md](docs/DISPLAY.md). The modem (QRTR/ModemManager) is in [docs/MODEM.md](docs/MODEM.md) and the
mobile-data (IPA) bring-up is in [docs/IPA.md](docs/IPA.md).

## Credits and licensing

See [CREDITS.md](CREDITS.md) and [LICENSES/README.md](LICENSES/README.md).
Firmware blobs are never redistributed; the user extracts them from their own stock ROM.
