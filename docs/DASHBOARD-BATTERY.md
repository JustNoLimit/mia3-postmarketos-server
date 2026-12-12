# Battery gauge / fuel gauge behaviour

The Mi A3 dashboard shows a battery percentage with a `~` prefix and an `est.` status.
That is deliberate: the `mia3-qg` driver is a **read-only OCV estimate**, not a
coulomb-counting fuel gauge. It is accurate at rest but moves with load. The
2026-11-26 measurements:

| Condition | `voltage_now` | QG `capacity` | Dashboard before fix | Dashboard after fix |
|---|---|---|---|---|
| idle, USB hold | 3.919 V | 55 % | 55 % | 56 % |
| 60 s CPU load | 3.84–3.86 V | 46–49 % | 48 % | 56 % |
| load removed | 3.917 V | 55 % | 55 % | 56 % |

`voltage_ocv` stayed at **3.919 V** throughout the load test. The old dashboard used
the 60 s median of `capacity`, which only delays the dip; a load longer than ~30 s
pulls the median down.

### Deployment result, 2026-11-26 03:15

The driver fix (below) was built by CI, installed, and loaded (`srcversion
46362BEBB3D5507D442E1F1`). Before the reboot it held `capacity` at **56 %** through a
20 s four-core load (it used to drop to 46 %). After the boot to slot b the QG reported
no good OCV (`voltage_ocv` → `-ENODATA`), so the driver and dashboard fell back. With
the 5 min median only, a 60 s four-core load still moved the dashboard 68 → 61. Adding
the 1 %/min display rate limit reduced the same load to **67 → 66** (raw capacity went
67 → 57). The displayed value lags a real charge/discharge by a few minutes; that is
acceptable for a server held near 50 %.

## Where the driver came from

`vendor/philipplinux/battery/mia3_qg.c` is not original work by the image author. Its
header says it is adapted from **Marc Lainez's** `qcom_pmi632_qg.c` in
[msm8953-mainline/linux PR #242](https://github.com/msm8953-mainline/linux/pull/242)
(GPL-2.0), written for the Fairphone 3's PMI632. The author kept the register reads and
the OCV-to-capacity table, and dropped:

- all PMIC register writes,
- the FIFO/IRQ setup and burst-average hold,
- the thermistor IIO channel,
- the upstream OCV guard.

The upstream continuation (`qcom_qg.c`, Val Packett, November 2026) still says
"Coulomb counting is not implemented yet" and only reports capacity when an OCV is
available:

```c
/* Without OCV, it's impossible to calculate state-of-charge.
 * Well, you could try, but you'd get *massive* load swings. */
if (!qg->ocv_uv)
    return -ENODATA;
```

The image's version instead computes `ocv2cap(vbat - current * rbatt)`. Because the
FIFO/IRQ setup was removed, `current_now` is usually 0 or tens of mA, while the real
load is 1–2 A; the compensation cannot work. That is the root cause of the jumps.

## Fixes

### Dashboard (deployed 2026-11-26)

`deploy/dashboard/server.py` uses `VOLTAGE_OCV` when it is plausible and close to
`VOLTAGE_NOW`; otherwise `battery.py` uses a 5 min median of `CAPACITY` and moves the
displayed value by at most 1 %/min. It also rejects out-of-range charger temperatures
and falls back to the PMIC die sensor.

Files on the phone:

- `/usr/lib/mia3-dashboard/server.py`
- `/usr/lib/mia3-dashboard/battery.py`
- pre-fix backup: `/home/user/backups/dashboard-20261126/`

### Driver (source patched, module rebuilt)

`vendor/philipplinux/battery/mia3_qg.c` now prefers `QG_S3_GOOD_OCV_V` for `CAPACITY`
and falls back to `vbat - I * R` only when the OCV is missing, out of range, or more
than 250 mV away from `voltage_now`. `rbatt_mohm` still exists for that fallback.
`vendor/philipplinux/battery/README.md` documents the measurements.

Build it with the `modules` GitHub Actions workflow
(`.github/workflows/modules.yml`) and install:

```sh
sudo install -m 644 mia3_qg.ko /lib/modules/7.2.3-sm61x5/extra/mia3_qg.ko
sudo rmmod mia3_qg && sudo modprobe mia3_qg
```

The module must be rebuilt against the running kernel version; the workflow pins
`v7.2.3-r0` and the phone's config. The vermagic must read
`7.2.3-sm61x5 SMP preempt mod_unload aarch64`. The 2026-11-26 CI artifact was installed
on the phone at `/lib/modules/7.2.3-sm61x5/extra/mia3_qg.ko` and loaded successfully.

See [INCIDENT-2026-11-26.md](INCIDENT-2026-11-26.md) for the boot-slot recovery that
followed the module installation (data was preserved).

## Charging is independent

`chargectl` does **not** read the fuel gauge. It uses the PMI632 IIO `vbat_sns`
voltage with its own 5 s relax measurement, OCV table and hold hysteresis. A jumpy
dashboard gauge cannot change the 50 % charge limit or the low-battery failsafe.
