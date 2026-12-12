# Modem bring-up (SM6125, SIM slot 2)

Makes ModemManager work on the mainline SM6125 port. See [docs/MODEM.md](../../docs/MODEM.md)
for the full explanation. Requires the `modemmanager`, `qmi-utils` and `qrtr` packages.

## Install

```sh
sudo install -m 755 mia3-modem-init.sh        /usr/local/sbin/mia3-modem-init.sh
sudo install -m 644 mia3-modem-init.service   /etc/systemd/system/mia3-modem-init.service
sudo install -m 644 78-mm-qcom-soc-dummy.rules /etc/udev/rules.d/78-mm-qcom-soc-dummy.rules
sudo install -m 644 60-mia3-wifi.conf          /etc/NetworkManager/conf.d/60-mia3-wifi.conf
sudo systemctl daemon-reload
sudo systemctl enable --now mia3-modem-init.service
sudo systemctl restart NetworkManager ModemManager
```

`mia3-modem-init.service` runs before `ModemManager.service`: it polls `qrtr://0`, creates
the dummy `wwan0` net port, switches the active SIM slot to the physical slot 2 and
activates its USIM as the primary GW provisioning session.

## Verify

```sh
mmcli -L
mmcli -m 0
mmcli -m 0 --sim 0
mmcli -m 0 --messaging-list-sms
```

## Uninstall

```sh
sudo systemctl disable --now mia3-modem-init.service
sudo rm /usr/local/sbin/mia3-modem-init.sh /etc/systemd/system/mia3-modem-init.service \
        /etc/udev/rules.d/78-mm-qcom-soc-dummy.rules /etc/NetworkManager/conf.d/60-mia3-wifi.conf
sudo ip link del wwan0
```
