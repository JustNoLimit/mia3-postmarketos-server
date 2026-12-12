# 5 GHz on the Mi A3 (WCN3990)

## Problem

The WCN3990 firmware reports EEPROM regdomain `0x809c` (country **CN**) over WMI. CN
disables 5470–5725 MHz (channels 100–140). The router's 5 GHz network is on channel 100
(5500 MHz), so it was invisible even though the hardware and driver support it.

`iw reg set GR` changes only the global domain; ath10k is a self-managed phy and stays CN.

Board-data edits (`bdwlan.bin`, `board-2.bin`) do **not** fix it: the host uses
`ar->hw_eeprom_rd` from the firmware's WMI `hal_reg_capabilities`, not the board-country
bytes we can edit.

## Fix

`patches/0004-ath-force-gr-regdomain.patch` rewrites the exact CN value in
`ath_regd_init()`:

```c
if (reg->current_rd == 0x809c)
        reg->current_rd = 0x812c;   /* GR / ETSI */
```

It is narrow: only this firmware's CN value is changed.

## Build

CI job `module` (workflow dispatch, `build_module = true`) builds only `ath.ko`:

```sh
git clone --depth 1 --branch v7.2.3-r0 https://codeberg.org/sm61x5-mainline/linux.git
# apply patches/series, then:
make ARCH=arm64 LLVM=1 LOCALVERSION= olddefconfig
make ARCH=arm64 LLVM=1 LOCALVERSION= modules_prepare -j"$(nproc)"
make ARCH=arm64 LLVM=1 LOCALVERSION= M=drivers/net/wireless/ath KBUILD_MODPOST_WARN=1 modules
```

Two gotchas:

- `LOCALVERSION=` must be set, otherwise `scripts/setlocalversion` appends `+` and the
  module's vermagic becomes `7.2.3-sm61x5+`, which the running kernel rejects
  (`Exec format error`).
- The phone's modules are zstd-compressed: install as `ath.ko.zst`
  (`zstd -19 ath.ko -o ath.ko.zst`).

## Install (phone)

```sh
KREL=$(uname -r)
CUR=$(modinfo -n ath)                 # .../ath.ko.zst
cp -a "$CUR" /home/user/backups/ath.ko.cn.zst
zstd -q -f -19 ath.ko -o /home/user/ath.ko.zst
cp -a /home/user/ath.ko.zst "$CUR"
depmod -a "$KREL"
modprobe -r ath10k_snoc ath10k_core ath
modprobe ath10k_snoc
```

Rollback: restore the backup, `depmod -a`, reload the modules.

## Boot persistence

The boot initramfs contains its own copy of `ath.ko.zst` (unpatched, CN). It is loaded
before the rootfs, so replacing the rootfs module alone does not survive a reboot.

`overlay/mia3-server/systemd/ath-regd-fix.service` runs before `NetworkManager.service`
and reloads ath10k from the rootfs:

```sh
modprobe -r ath10k_snoc ath10k_core ath
modprobe ath10k_snoc
```

It is a no-op when the phy is already GR. Install:

```sh
install -m 755 overlay/mia3-server/scripts/ath-regd-fix.sh /usr/local/sbin/
install -m 644 overlay/mia3-server/systemd/ath-regd-fix.service /etc/systemd/system/
systemctl daemon-reload
systemctl enable ath-regd-fix.service
```

## Verified (2026-11-25)

```
iw reg get
phy#7
country GR: DFS-ETSI
  (5150 - 5250 @ 80), ...
  (5250 - 5350 @ 80), ... DFS
  (5470 - 5725 @ 160), ... DFS
  (5725 - 5875 @ 80), ...

iw dev wlan0 scan
BSS ... freq: 5500.0
  SSID: MyWiFi
```

`dmesg`: `EEPROM regdomain: 0x812c`, `Country alpha2 being used: GR`.

The phone can stay on 2.4 GHz or connect to the 5 GHz SSID; the channels are now
available. 100–140 remain DFS/passive, which is fine for a client.

After a reboot test the phone associated on channel 100 at 80 MHz, 433 Mbit/s, -42 dBm,
with the `ath-regd-fix` service active.

## Pitfalls (2026-12-12)

- **Do not set `options cfg80211 ieee80211_regdom=GR`** in `/etc/modprobe.d/`. With it,
  the phy reports `country GR` after the patched `ath` loads, but channels 100–144 stay
  `(disabled)`. Without it the same module enables them as `no IR, radar detection`
  (passive, fine for a client) and the channel-112 AP shows up in scans.
- Reloading `ath10k_snoc` several times in one boot can wedge the WLAN firmware (it runs
  on the modem): TX fails with `-108`, and the next load logs
  `host capability request rejected: 90` and creates no `wlan0`. Only a reboot recovers.
  Load the patched module once per boot (initramfs or `ath-regd-fix` before
  NetworkManager), not repeatedly by hand.

## Verified with the r7 kernel package (2026-12-13)

With the kernel package (patch 0004 built in, so the initramfs `ath.ko` is patched)
installed and no `cfg80211` modprobe option, the phy comes up as GR at boot with no
module reload and no `ath-regd-fix` service:

```
ath: EEPROM regdomain: 0x812c
ath: Country alpha2 being used: GR
5560.0 MHz [112] (26.0 dBm) (no IR, radar detection)
```

NetworkManager profile on the 5 GHz SSID (same static address as the 2.4 GHz profile,
`connection.autoconnect-priority 10`, 2.4 GHz kept at 0 as fallback,
`wifi.powersave 2`): associated on channel 112, 80 MHz, VHT-MCS 9, 433 Mbit/s,
-34 dBm; 60 s ping from the LAN: 0 % loss, 5 ms average.

## Maintenance

- Kernel bumps overwrite `/lib/modules/<ver>/.../ath.ko.zst`; reinstall the patched
  module after every kernel package upgrade (or ship it in `mia3-modules`).
- The full kernel package built by CI includes patch `0004`, so a fresh image will carry
  the fix without a manual module swap.
