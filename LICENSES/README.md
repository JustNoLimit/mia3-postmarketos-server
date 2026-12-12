# Licensing

This repository mixes components with different licenses. Keep the boundaries intact.

| Path | License | Notes |
|---|---|---|
| `pmaports/` (submodule/fork) | GPL-2.0 | Nura/pmaports upstream |
| `modules/` | GPL-2.0 | out-of-tree kernel modules |
| `overlay/mia3-server/` | project license (TBD) | original integration work |
| `patches/` | GPL-2.0 | kernel DTS patches |
| `build/`, `scripts/`, `docs/` | project license (TBD) | original work |
| `vendor/philipplinux/` | PolyForm Noncommercial 1.0.0 | unmodified reference tree; modules GPL-2.0 |
| firmware blobs | proprietary | **never committed** |

## Rules

1. Do not copy author userland code into GPL-2.0 directories (or vice versa) without a
   compatible license decision.
2. Keep `CREDITS.md` and per-file notices when vendoring.
3. Do not add firmware, extracted partitions, or device dumps.
4. Before making the repository public, choose a license for original work and add the full
   texts under `LICENSES/`.

Reference texts:

- GPL-2.0: https://www.gnu.org/licenses/old-licenses/gpl-2.0.html
- PolyForm Noncommercial 1.0.0: https://polyformproject.org/licenses/noncommercial/1.0.0/
