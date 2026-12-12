# Dashboard battery fix (2026-11-26)

These are the `server.py` and `battery.py` installed in `/usr/lib/mia3-dashboard` on
the phone (the image's 2026-10-17 dashboard), plus two changes:

1. **Stable percentage.** `battery_info()` prefers `POWER_SUPPLY_VOLTAGE_OCV` over the
   instantaneous `mia3_qg` `CAPACITY`. The OCV is used only when it is 3.0–4.5 V and
   within 250 mV of `VOLTAGE_NOW` (so a stale OCV after a long drain is rejected);
   otherwise it uses a 5 min median of `CAPACITY` and moves the displayed value by at
   most 1 %/min. A 60 s CPU load now moves the gauge by one point instead of ten.
2. **Temperature sanity.** `iio_battery()` rejects a charger-ADC reading outside
   −20…120 °C and falls back to `in_temp_die_temp_input`; the PMIC occasionally
   returned 377400 (377.4 °C) for one sample.

Why: the read-only `mia3_qg` driver computes capacity from instantaneous `vbat`; under
CPU load the voltage sags ~70 mV and the gauge jumped 55 % → 46 % → 55 %. The QG's
`voltage_ocv` stayed at 3.919 V through the same load. After a reboot the QG can report
`-ENODATA` for OCV until it has a good sample, hence the slow fallback. Details and
measurements: [docs/DASHBOARD-BATTERY.md](../../docs/DASHBOARD-BATTERY.md).

## Install

```sh
sudo install -m 644 server.py battery.py /usr/lib/mia3-dashboard/
sudo -u user env XDG_RUNTIME_DIR=/run/user/1000 \
    DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus \
    systemctl --user restart mia3-dashboard
```

Back up the two original files first. The unit is `/etc/systemd/user/mia3-dashboard.service`;
it runs as `user` and reads the files root-owned 0644.

## Rollback

Restore the previous `server.py`/`battery.py` and restart the same user unit. The
2026-11-26 pre-fix copies on the phone are in
`/home/user/backups/dashboard-20261126/`.
