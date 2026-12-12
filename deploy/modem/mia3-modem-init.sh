#!/bin/sh
# Mi A3 modem bring-up for ModemManager.
#
# Two quirks are handled here:
#   1. ModemManager refuses a QMI-only modem ("Failed to find a net port"),
#      so a dummy wwan0 port is provided and tagged as part of qcom-soc
#      (/etc/udev/rules.d/78-mm-qcom-soc-dummy.rules).
#   2. The SIM sits in physical slot 2. Switching the active slot makes it
#      logical slot 1; its USIM is then activated as the primary GW session
#      so ModemManager finds a SIM.
#
# The modem firmware boots asynchronously, so the QRTR node is polled first.
set -u

log() { echo "mia3-modem-init: $*"; }

# 1. Wait for the modem QRTR node.
i=0
while [ "$i" -lt 60 ]; do
    if qmicli -d qrtr://0 --dms-get-ids >/dev/null 2>&1; then
        break
    fi
    i=$((i + 1))
    sleep 2
done
if [ "$i" -ge 60 ]; then
    log "modem QRTR node never appeared"
    exit 1
fi

# 2. Dummy net port so ModemManager accepts the QMI modem.
ip link show wwan0 >/dev/null 2>&1 || ip link add wwan0 type dummy
ip link set wwan0 up

# 3. Physical slot 2 -> logical slot 1, then activate its USIM.
qmicli -d qrtr://0 --uim-switch-slot=2 >/dev/null 2>&1 \
    || log "switch-slot failed (already on slot 2?)"
sleep 2
qmicli -d qrtr://0 --uim-change-provisioning-session="session-type=primary-gw-provisioning,activate=yes,slot=1,aid=A0000000871002FF49FFFF89040B00FF" >/dev/null 2>&1 \
    || log "provisioning session failed (already active?)"

exit 0
