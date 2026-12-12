# Local display / AMOLED burn-in policy

The phone is a headless server; the screen is used only for occasional on-device
maintenance. The local `mia3-display` service now follows this policy:

- **Blank at boot.** The panel is painted black after the service starts; an unattended
  reboot does not leave a static dashboard or console on the AMOLED panel.
- **Power key only.** A short press cycles:
  1. local dashboard,
  2. terminal (fbcon tty1 + `buffyboard`),
  3. blank.
  Touch is ignored while blank, so a stray tap or a pocket press cannot wake the panel.
- **Brightness 50 %.** `mia3-brightness.sh` sets `max_brightness / 2` before the display
  starts (511/1023 on this panel).
- **Dark UI.** The dashboard uses the author's dark theme; the terminal is short-lived.
  AMOLED black pixels are off, which is the burn-in protection.
- **5 min idle auto-blank.** `--timeout 300`: any touch (including the on-screen
  keyboard) or power press resets the timer; if the screen is left on, it goes black
  after 5 minutes. The third power press still blanks it immediately.

The service grabs the power key with `EVIOCGRAB`, so the key no longer reaches other
listeners. A short press cycles the views; a ~3 s hold is ignored; the PMIC's ~12 s hold
is still a hard reset. Shut down from the dashboard's Power tab or over SSH.

### tty2 / sway is disabled

With the display service on tty8, tty2 was inactive; `getty@tty2` started sway and it
exited again every ~10 s (systemd restart counter climbing). `getty@tty2` is now
**disabled**; only `getty@tty1` remains, which is the local terminal used by the power
cycle. The display's tty2-4 tab strip therefore falls back to tty1. Re-enable with
`sudo systemctl enable --now getty@tty2` if sway workspaces are needed again.

## Better idea / recommendation

For 99 % of the time, use the **web dashboard** at `http://192.168.1.10:8090/` and
leave the local panel blank. The local display is an emergency console, not a status
monitor. The 5 min idle auto-blank is enabled and resets on touch/power; the third
power press still blanks immediately.

## What was broken

`mia3-display.service` was restarting every 5 s with `226/NAMESPACE`:

```
Failed to set up mount namespacing: /home/user: No such file or directory
```

The `user` account was deleted on 2026-11-26; the unit and `display.py` still referenced
`/home/user`. The service unit now uses `/home/user`, and `HOME_DIR`/`WRITABLE` in
`display.py` were changed to match. The initial blank and touch-wake changes are in
`deploy/display/display.py`.

## Install / test

See [deploy/display/README.md](../deploy/display/README.md). Quick test without the
physical key:

```sh
sudo systemctl kill -s USR1 mia3-display   # dashboard
sudo systemctl kill -s USR1 mia3-display   # terminal
sudo systemctl kill -s USR1 mia3-display   # blank
```

The screen should be black now; a physical short power press should behave the same.
