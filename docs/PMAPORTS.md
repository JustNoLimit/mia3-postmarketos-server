# pmaports tracking

`pmaports/` is a git submodule of the Nura pmaports repository:

```
https://gitlab.postmarketos.org/postMarketOS/pmaports.git
```

The canonical postmarketOS URL redirects to `gitlab.nura.eco`. Keep the canonical form in
`.gitmodules`: pmbootstrap only recognizes the official remote URL when it inspects the
aports repository.

Pinned baseline: `fa1fa51` (2026-11-25, `main`). The author's 2026-10-17 image used the
older commit `ec98ddd`; upstream has since moved but still carries both the device and
kernel packages.

## Commands

```sh
git clone --recurse-submodules <this-repo>
# or after a normal clone:
git submodule update --init --depth 1

# bump deliberately
cd pmaports
git fetch origin
git log --oneline origin/main -10
git checkout <new-commit>
cd ..
git add pmaports
git commit -m "pmaports: bump to <new-commit>"
```

## Local packages to add

- `device/testing/mia3-modules` — out-of-tree modules
- `device/testing/mia3-server` — server overlay
- `device/testing/firmware-xiaomi-laurel-cdsp` — extraction script, no blobs

## Rules

- Do not vendor firmware.
- Keep upstreamable fixes in separate commits.
- Rebase `patches/` on every kernel bump; rebuild modules and the DTB.
