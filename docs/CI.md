# CI (GitHub Actions)

Workflow: `.github/workflows/ci.yml`. Private repository, so runs consume Actions minutes.

## On push / PR

1. **shellcheck** on `scripts/*.sh`.
2. **patch check**: clone `sm61x5-mainline` at `v7.2.3-r0` and apply the DTS series with
   GNU `patch --fuzz=3`. The series is not `git am` clean: patches 0002/0003 overlap
   context added by 0001 and need fuzz 1. This mirrors `abuild`/`default_prepare`.

## Manual kernel build

Actions → *ci* → *Run workflow* → `build_kernel = true`.

The job:

1. checks out the repo with the `pmaports` submodule,
2. installs pmbootstrap from `gitlab.nura.eco/postMarketOS/pmbootstrap`,
3. copies `overlay/pmaports/device/testing/linux-nura-qcom-sm61x5` over the pinned
   pmaports tree (our kernel APKBUILD + 3 patches + config),
4. writes a pmbootstrap config pointing at the submodule,
5. runs `pmbootstrap build --arch aarch64 linux-nura-qcom-sm61x5`,
6. uploads the resulting `.apk` as an artifact (`kernel-packages`, 14 days).

## pmbootstrap quirks encoded in CI

- The pmaports remote must be the Nura URL (`https://gitlab.nura.eco/nura/pmaports.git`);
  pmbootstrap 3.13 fails with "could not find remote name" for any other URL. The
  submodule uses that URL and the job also sets it explicitly.
- The work folder must exist **and** contain `version` with the current
  `pmb.config.work_version` (currently `8`), otherwise pmbootstrap refuses to start.
- The runner has passwordless sudo, so pmbootstrap can create chroots.

## Fast module build

Actions → *ci* → *Run workflow* → `build_module = true` builds only `ath.ko` (about 3
minutes) with `modules_prepare` + `M=drivers/net/wireless/ath`. It uploads the `ath-module`
artifact. The job sets `LOCALVERSION=` so the vermagic has no `+` suffix; the install
procedure is in [5GHZ.md](5GHZ.md).

## Out-of-tree module build (mia3_qg)

Workflow: `.github/workflows/modules.yml`. It runs on pushes that touch
`vendor/philipplinux/battery/**` (and manually via *Run workflow*), reuses the pinned
kernel tree/config, and builds `mia3_qg.ko` with the same `modules_prepare` setup as
the ath job. The artifact is `mia3-qg-module` (14 days).

Install the artifact on the phone with the same kernel version:

```sh
sudo install -m 644 mia3_qg.ko /lib/modules/7.2.3-sm61x5/extra/mia3_qg.ko
sudo rmmod mia3_qg && sudo modprobe mia3_qg
```

Check `modinfo mia3_qg.ko | grep vermagic`; it must be
`7.2.3-sm61x5 SMP preempt mod_unload aarch64`. The dashboard battery rationale is in
[DASHBOARD-BATTERY.md](DASHBOARD-BATTERY.md).

## Not implemented yet

- Full image build (`pmbootstrap install` + `pmbootstrap export`) and artifact upload.
- Caching of the pmbootstrap chroots/packages to cut build time.
- Release job (tag → image + SHA256SUMS + flash script).
