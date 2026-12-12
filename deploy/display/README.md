# Local power-button display (AMOLED-friendly)

These are the installed 2026-10-17 `mia3-display` files plus the 2026-11-26 changes:

- `display.py` is the image's installed version (the author's `display.py`, same
  attribution/licence as `vendor/philipplinux/display/`), patched to:
  - use `/home/user` for `HOME_DIR`/`WRITABLE` (the old `user` account was removed),
  - start with the AMOLED panel **blank** instead of the console,
  - ignore touch in the blank view, so only the power key can wake the screen,
- `mia3-display.service` uses `/home/user` in `ReadWritePaths` (the old `/home/user`
  made systemd fail with `226/NAMESPACE` after the account was deleted) and sets the
  backlight to 50 % via `ExecStartPre`,
- `mia3-brightness.sh` writes `max_brightness / 2` to the panel.

## Behaviour

| Short power press (from blank) | Result |
|---|---|
| 1st | local dashboard (PIL/framebuffer, dark theme) |
| 2nd | terminal: fbcon tty1 with `buffyboard` on-screen keyboard |
| 3rd | blank: black AMOLED pixels, touch ignored |

The power key is grabbed with `EVIOCGRAB` (`--exclusive-power-key`), so other input
listeners do not see it. A ~3 s hold is ignored by this service; the PMIC's ~12 s hold
is still a hard reset. Use the dashboard's Power tab or SSH for a clean poweroff.

The screen is black after boot and stays black until a short power press. Brightness is
50 % when a view is visible. There is no touch wake. A view auto-blanks after **5
minutes of inactivity** (`--timeout 300`); touch (including the on-screen keyboard) or
the power key resets the timer. The third power press still blanks it immediately.

On this server `getty@tty2`/sway is **disabled**: with the display on tty8 it restarted
every ~10 s. The local terminal is tty1; the display's tty2-4 tabs fall back to tty1.
Re-enable with `sudo systemctl enable --now getty@tty2` if sway is needed.

## Install

```sh
sudo install -m 755 mia3-brightness.sh /usr/local/sbin/mia3-brightness.sh
sudo install -m 644 display.py /usr/lib/mia3-display/display.py
sudo install -m 644 mia3-display.service /etc/systemd/system/mia3-display.service
sudo systemctl daemon-reload
sudo systemctl restart mia3-display
```

Back up the original `display.py` and unit first. Check:

```sh
systemctl status mia3-display
cat /sys/class/backlight/5e94000.dsi.0/brightness
cat /sys/class/backlight/5e94000.dsi.0/max_brightness
```

`brightness` should be half of `max_brightness` (1023 on the Mi A3, so 511).

## Test without pressing the key

`display.py` treats `SIGUSR1` as a short power press:

```sh
sudo systemctl kill -s USR1 mia3-display   # dashboard
sudo systemctl kill -s USR1 mia3-display   # terminal
sudo systemctl kill -s USR1 mia3-display   # blank
journalctl -u mia3-display -n 10 --no-pager
```

The log should show `Dashboard frame submitted`, `Display view: terminal`, then
`Display view: blank`.

## Why not DPMS off?

The author's code deliberately uses **black pixels** on the AMOLED panel instead of a
DPMS power cycle, because the panel power cycle was unreliable on this device. Black
AMOLED pixels are off; this avoids burn-in without risking an unwakeable panel.
