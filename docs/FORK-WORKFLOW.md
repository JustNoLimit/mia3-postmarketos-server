# Fork workflow

The fork stays small by treating upstream as the source of truth and keeping only the delta.

## What lives where

| Layer | Owner | Update strategy |
|---|---|---|
| Nura pmaports | upstream | submodule bump, deliberate |
| sm61x5-mainline kernel | upstream | tag bump + patch rebase |
| DTS patches | this fork | `git am`, send generic ones upstream |
| modules | this fork | rebuild on every kernel bump |
| server userland | this fork | refactor from `vendor/`, package as `mia3-server` |
| OpenClaw image | upstream | image tag bump after backup |

## Version pins

`build/versions.env` holds the current pins. Update it in the same commit as the bump.

## Sync procedure

```sh
# 1. inspect upstream
git -C pmaports fetch origin
git -C pmaports log --oneline HEAD..origin/main

# 2. bump deliberately
git -C pmaports checkout <new-commit>
git add pmaports build/versions.env
git commit -m "pmaports: bump to <new-commit>"

# 3. rebase the patch series on the new kernel tag
scripts/apply-patches.sh /path/to/linux

# 4. rebuild modules against the new kernel
#    (build env, not the phone)

# 5. rebuild mia3-server and the image

# 6. run docs/TESTING.md on the device

# 7. tag
git tag -a v<date> -m "device image <date>"
git push --follow-tags
```

## Patch lifecycle

1. Keep every patch as `git format-patch` output with a real commit message.
2. If a patch is generic, open an upstream MR and mark it in `patches/series` as `pending-upstream`.
3. When merged, drop it from `series` in the same commit that bumps the kernel.
4. Never carry a decompiled DTB; regenerate from DTS on every build.

## Release checklist

- [ ] `build/versions.env` updated
- [ ] patch series applies cleanly
- [ ] modules build against the exact kernel
- [ ] image boots, test matrix passes
- [ ] OpenClaw backup taken before any state migration
- [ ] `flash.sh` + SHA256SUMS published
- [ ] firmware not included anywhere in the artifact

## Maintenance cadence

- monthly: upstream bump + rebuild
- before every change: verified OpenClaw backup
- after every kernel bump: re-test Wi-Fi, charge limit, thermals, Docker networking
