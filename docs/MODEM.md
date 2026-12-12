# Modem (SM6125 / Mi A3, slot 2 SIM)

State as of 2026-12-12: **ModemManager works** — the SIM is read, the modem registers on
the network (LTE) and SMS is usable. Mobile **data** does not work yet: the mainline
device tree has no IPA/bam-dmux node, so there is no real WWAN netdev (see below).

## Result

```
$ mmcli -L
/org/freedesktop/ModemManager1/Modem/0 [QUALCOMM INCORPORATED] 0

$ mmcli -m 0
  ports: qrtr0 (qmi), wwan0 (net)
  state: registered, power state: on, access tech: lte, signal 59%
  operator name: WIND GR, registration: home, packet service: attached
  imei: <redacted>

$ mmcli -m 0 --sim 0
  imsi: <redacted>, iccid: <redacted>, operator: NOVA
  initial bearer apn: gint.b-online.gr
```

SMS works (`mmcli -m 0 --messaging-list-sms`); voice calls expose the MM API (not tested
with audio routing). This survives a full reboot.

## How it works

Three pieces, installed by `deploy/modem/`:

1. **QRTR/QMI** — `qcom_q6v5_pas` boots the modem firmware, `qrtr`/`qrtr_smd` bind to the
   `IPCRTR` glink edge, `rmtfs` + the in-kernel `qcom_pd_mapper` serve the modem's files.
   The modem is QRTR node 0; node 1 is the AP (rmtfs/TFTP).
2. **Dummy net port** — ModemManager refuses a QMI-only modem
   (`Failed to find a net port in the QMI modem`, `mm-base-modem.c`). A `wwan0` dummy
   interface is created and tagged as part of the `qcom-soc` device so MM accepts the
   modem:
   - `/etc/udev/rules.d/78-mm-qcom-soc-dummy.rules`:
     `ENV{ID_MM_PHYSDEV_UID}="qcom-soc", ENV{ID_MM_DEVICE_PROCESS}="1", ENV{ID_MM_CANDIDATE}="1", ENV{ID_MM_PORT_TYPE_NET}="1"`
   - `ID_MM_DEVICE_PROCESS=1` is required because MM forbids virtual devices.
   - NetworkManager leaves `wwan0` unmanaged (`60-mia3-wifi.conf`).
3. **SIM slot 2** — the SIM is in physical slot 2; MM only looks at the primary GW
   provisioning session. `mia3-modem-init.sh` switches the active slot to 2 (it becomes
   logical slot 1) and activates its USIM as the primary session before MM starts:
   `--uim-switch-slot=2` then
   `--uim-change-provisioning-session="session-type=primary-gw-provisioning,activate=yes,slot=1,aid=A0000000871002FF49FFFF89040B00FF"`.
   The service runs before `ModemManager.service` and polls `qrtr://0` until the modem
   firmware is up.

Manual control-plane access still works without MM:

```sh
sudo qmicli -d qrtr://0 --dms-get-ids
sudo qmicli -d qrtr://0 --uim-get-card-status
sudo qmicli -d qrtr://0 --nas-get-serving-system
```

Packages installed: `modemmanager`, `qmi-utils`, `qrtr` (Alpine edge; `apk add` also
rebuilt `/boot/boot.img` via mkinitfs).

## Why mobile data does not work

The modem is attached (`packet service: attached`) and MM has the APN, but there is no
real WWAN netdev: the mainline SM6125 DT has **no IPA node and no bam-dmux node**
(`ipa.ko`/`rmnet.ko` load but nothing binds), so `wwan0` is a dummy. MM's data connection
cannot carry traffic. Fixing this needs DT/driver work for IPA (the modem exposes an
`IPA control service` on QRTR, so the firmware side exists). The bring-up work, patches
and the current boot blocker are in [IPA.md](IPA.md).

## Wi-Fi coexistence (2026-12-12)

The earlier ath10k firmware crash (`firmware crashed!`, TX `-108`, then
`host capability request rejected: 90` on reload) was caused by manually loading
`ipa`/`rmnet` while Wi-Fi was up, **not** by the modem going online: with those modules
unloaded, MM brings the modem online and registers while Wi-Fi stays connected.

Recovery if Wi-Fi ever comes up `unavailable`: `sudo ip link set wlan0 up` (scan MAC
randomization is already disabled in `60-mia3-wifi.conf`). The USB gadget
(`user@172.16.42.1`) stays reachable when Wi-Fi is down.
