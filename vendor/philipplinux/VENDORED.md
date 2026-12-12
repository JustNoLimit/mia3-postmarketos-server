# Vendored: philipplinux/mia3-postmarketos

- Source: https://github.com/philipplinux/mia3-postmarketos
- Commit: `d8ccf17637fe96491eea797a1ebc634949376d12`
- Vendored: 2026-11-25
- License: PolyForm Noncommercial 1.0.0 (see `LICENSE`), except files with their own
  SPDX header (kernel modules are GPL-2.0) and `pmaports/` patches (they keep the kernel's
  GPL-2.0).

## Modifications

None. Files are unmodified copies of the commit above.

Excluded on purpose:

- `.git/`, `.github/`, `AGENTS.md` — upstream metadata, not part of the artifact
- `dts/k7.dtb` — prebuilt DTB with raw phandles; must be regenerated from source
  (`dts/k7.dts` + `dts/cpufreq-hw-decompiled-dts.patch`)

## Why vendor

This is the reference implementation of the device's server features: modules, dashboard,
charge limit, thermal guard, audio, firmware extraction, kernel DTS patches, build scripts.
Our overlay packages and refactors these pieces; keeping the original tree makes the
provenance and license boundary explicit.

## Updating

Copy a newer commit the same way, update this file, and diff against the previous tree
before adapting anything into `overlay/` or `modules/`.
