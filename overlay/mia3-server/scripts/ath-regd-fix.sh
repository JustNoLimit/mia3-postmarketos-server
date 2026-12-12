#!/bin/sh
# The boot initramfs loads an unpatched ath.ko (firmware country CN).
# Reload the module from the rootfs, where the GR-regdomain build is installed,
# before NetworkManager starts.
set -u
LOG=/var/log/ath-regd-fix.log
exec >>"$LOG" 2>&1
echo "=== $(date) ==="

if iw reg get 2>/dev/null | grep -q "country GR"; then
    echo "already GR"
    exit 0
fi

modprobe -r ath10k_snoc ath10k_core ath 2>/dev/null || true
sleep 1
modprobe ath10k_snoc 2>/dev/null || true
sleep 2
iw reg get 2>/dev/null | grep -A2 "^phy#" | head -8
