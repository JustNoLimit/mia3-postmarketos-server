# Mobile data (IPA) bring-up on SM6125

Status: **IPA and mobile data work** (r8/r9; see "Mobile data works" below). The modem control plane works (see
[MODEM.md](MODEM.md)); mobile data needs the IPA data path, which the mainline SM6125
device tree does not describe. This document records everything learned so far.

## Why IPA

The modem is attached and MM has the APN (`gint.b-online.gr`), but there is no real WWAN
netdev: `wwan0` is a dummy used only to satisfy ModemManager. On QRTR the modem exposes an
**`IPA control service`** (service 49, node 0), i.e. the firmware is IPA-based.

The values below come from the **stock LineageOS live device tree** of this phone
(`/proc/device-tree/soc/qcom,ipa@5800000`), not from the `sm6150.dtsi` in the downstream
kernel source. That file describes SM6150 (`0x1e00000`, IRQ 311/432, SIDs 0x1520) and
is wrong for SM6125/trinket; the first 0005/0006 patches used it by mistake.

| Stock (trinket) | Value |
|---|---|
| `reg` (ipa-base, gsi-base) | `0x5800000 0x34000`, `0x5804000 0x2c000` |
| interrupts | GIC SPI 257 (ipa), 259 (gsi) |
| `qcom,ipa-hw-ver` | `0x10` = IPA v4.2, `qcom,ee = 0` |
| clock | `rpmcc` IPA clock |
| SMMU SIDs | AP `0xe0` (+ `additional-mapping 0xc123000 0x2000`), WLAN `0xe1`, uC `0xe2` |
| firmware | `qcom,ipa_fws`: `pil-tz-generic`, PAS id 15, `ipa_fws`, region `0x57500000` (64K) |
| GSI region | `0x57510000` (0x5000) |

Mainline QCM2290 (`agatti.dtsi`) uses the **same IPA block** (v4.2, `0x5840000`, SPI
257/259, RPM IPA clock), so patch 0005 follows its node layout.

## Pieces

| Piece | Where | Notes |
|---|---|---|
| IPA v4.2 driver | `drivers/net/ipa/data/ipa_data-v4.2.c` | used via the `qcom,sc7180-ipa` fallback compatible; no driver patch |
| IPA clock | `RPM_SMD_IPA_CLK` | in `sm6125_clks[]` |
| IPA firmware | `ipa_fws.mdt` + `.b00..b04` from the stock `vendor` partition (`firmware/`) | install to `/lib/firmware/qcom/sm6125/xiaomi/laurel/`. `mlipay.*` is the Xiaomi Pay trustlet, **not** IPA |
| IPA memory | laurel DTS `ipa_fw_mem` @0x57500000 (64K), `ipa_gsi_mem` @0x57510000 | the board DTS already overrides the dtsi values |
| SMP2P | `smp2p-mpss` from patch 0003 | 0005 adds the `ipa` out/in entries |

## Patch 0005

- `smp2p_ipa_1_out/in` (`qcom,entry-name = "ipa"`) under `smp2p-mpss`.
- `ipa@5840000`: compatible `"qcom,sm6125-ipa", "qcom,sc7180-ipa"`; reg `ipa-reg`
  `0x5840000/0x7000`, `ipa-shared` `0x5847000/0x2000`, `gsi` `0x5804000/0x2c000` (the
  driver needs all three; without `ipa-shared` probe fails); SPI 257/259 + smp2p 0/1;
  SIDs `0xe0`, `0xe2`; `sram = <&ipa_modem_tables>`.
- `ipa_modem_tables: sram@c123000` (0x2000), a bare node for the downstream
  `additional-mapping`. Without `sram` the driver would map SC7180's IMEM address.
- Board: `qcom,gsi-loader = "self"`, `memory-region = <&ipa_fw_mem>`,
  `firmware-name = "qcom/sm6125/xiaomi/laurel/ipa_fws.mdt"`.
- No `interconnects`: the property is optional at runtime, and SM6125 has no providers.

## Build environment

The Pi is too slow; the build runs on a separate Linux PC (user
`user`). Kernel source is a shallow clone of `codeberg.org/sm61x5-mainline/linux` tag
`v7.2.3-r0` at `~/mia3-build/linux`; the kernel config is
`~/mia3-build/pkg/config-nura-qcom-sm61x5.aarch64` (copied from the repo overlay).

```sh
cd ~/mia3-build/linux
cp ../pkg/config-nura-qcom-sm61x5.aarch64 .config
make LOCALVERSION= ARCH=arm64 LLVM=1 olddefconfig
make LOCALVERSION= ARCH=arm64 LLVM=1 -j12
```

Key build facts:

- **Vermagic must be exactly `7.2.3-sm61x5`.** A dirty git tree makes
  `scripts/setlocalversion` append `+`; passing `LOCALVERSION=` (empty but set) suppresses
  it while keeping `CONFIG_LOCALVERSION="-sm61x5"`.
- **BTF:** Ubuntu's `pahole` (dwarves) generates BTF that this kernel rejects
  (`failed to validate module [ipa] BTF: -22`, `BPF: Invalid name`). `modprobe` then fails
  with "Invalid argument". Workarounds used: strip `.BTF`/`.BTF.ext` from `ipa.ko`
  (`aarch64-linux-gnu-objcopy --remove-section=.BTF --remove-section=.BTF.ext`), and the
  current build disables `CONFIG_DEBUG_INFO_BTF`/`CONFIG_DEBUG_INFO_BTF_MODULES`.
- Config diff vs the device's `/boot/config` is only compiler-version strings
  (Alpine clang 23.1.3 vs Ubuntu clang 21.1.8).
- Outputs: `arch/arm64/boot/Image.gz` (~11.56 MB, same size class as the original
  `vmlinuz`) and `drivers/net/ipa/ipa.ko`.

## How the phone boots (important)

- `/boot` is a separate ext2 partition (`/dev/loop0p1`) mounted at `/boot`.
- The phone boots from **`boot_b`** (`/dev/sde32`, 64 MB). `mkinitfs`/`boot-deploy` only
  write `/boot/boot.img`; they do **not** flash `boot_b`. A new boot.img must be written
  with `dd if=/boot/boot.img of=/dev/disk/by-partlabel/boot_b bs=1M conv=fsync` or
  `fastboot flash boot_b <img>`.
- Boot image is Android v0, `page_size=4096`; the DTB is appended to the kernel field
  (`kernel = Image.gz + DTB`, `kernel_size = len(Image.gz)+len(DTB)`).
- `fastboot boot` is **not supported** by this bootloader ("unknown command").

### Recovery (used several times)

Known-good image: `~/mia3-image/mia3-postmarketos-generic-20261017/boot.img` (original
install image; has the MPSS node, no IPA node). From the Pi:

```sh
sudo fastboot --set-active=b
sudo fastboot flash boot_b /home/user/mia3-image/mia3-postmarketos-generic-20261017/boot.img
sudo fastboot reboot
```

Manual step: force power off (hold power ~15-20 s), then Volume-Down + Power for fastboot.
A failed boot makes the bootloader fall back to slot a; `fastboot --set-active=b` fixes it.

## Boot failures: root cause (solved 2026-12-12)

Every boot.img with a self-built kernel showed a black screen and never enumerated on
USB, while the stock image booted. Packing was ruled out (the repack tool reproduces the
stock boot.img byte for byte, including the header SHA-1 id), and so was the toolchain (a
pmbootstrap/Alpine clang 23 build failed the same way).

Cause: `CONFIG_DEBUG_INFO_BTF_MODULES=y` with `CONFIG_MODULE_ALLOW_BTF_MISMATCH` unset.
Every build produces a different vmlinux BTF, so the kernel **rejects every module from
another build** (`failed to validate module [x] BTF: -22`). The stock initramfs and rootfs
carry the stock build's modules, and both USB networking (`libcomposite`, `u_ether`,
`usb_f_ncm`) and the display (`msm`, panel) are modules. The kernel was running, but with
no USB gadget and no display it looked dead. The ABL source agrees: a rejected image
drops to fastboot; a black screen means ABL had already jumped into the kernel.

Fix: `CONFIG_MODULE_ALLOW_BTF_MISMATCH=y` (kernel package r7). Such modules now load
with `Kernel module BTF mismatch detected`. Verified: r7 built with pmbootstrap, packed
with the stock DTB and stock initramfs, boots; Wi-Fi, USB, Docker services and the
modem (ModemManager) all come up.

Debug aid: replacing `quiet splash` in the header cmdline with
`console=tty0 loglevel=7 fbcon=nodefer ignore_loglevel` prints the kernel log on the
panel. `fastboot getvar slot-retry-count:b` decreases by one per attempted boot.

## Results (2026-12-13, r8)

- With the modem never started, `modprobe ipa` gives `IPA driver initialized` and
  `IPA driver setup completed successfully`. Starting the modem afterwards gives
  `received modem starting/running event`, `rmnet_ipa0`, and ModemManager picks up the
  qcom-soc modem; `simple-connect` creates `qmapmux0.0` (mux 1).
- **Do not stop a running modem** (`echo stop > .../remoteproc0/state`). On this phone it
  breaks RPM (`l10: failed to set load: -ETIMEDOUT`), crashes ADSP/CDSP and hard-locks a
  CPU. Both early "IPA hangs" were this, not the IPA driver (found via ramoops:
  `/var/lib/systemd/pstore/console-ramoops-0`, which survives a warm reset but not a
  long-press power-off).
- Boot order is set with `/etc/modprobe.d/ipa.conf`: `softdep qcom_q6v5_pas pre: ipa`.
  The dummy `wwan0` is only created when `rmnet_ipa0` is missing.
- Pitfall: blacklisting `qcom_q6v5_pas` together with `kernel.*lockup_panic=1` caused a
  boot loop; recovered with a boot.img whose cmdline has `nowatchdog`.

## Mobile data works (2026-12-13)

Cause of `cm no-service`: the modem boots with the **default data subscription (DDS) =
secondary**, but the SIM is on the primary subscription. Stock Android fixes this through
qcril, which sends QMI **DSD** (service 42) `SWITCH_DDS` (`0x4E`, TLV `0x01` = 1 for
primary) before data calls; `GET_CURRENT_DDS` is `0x4F`. libqmi/qmicli/ModemManager have
neither, so `deploy/modem/mia3-dds.py` sends the raw message over an `AF_QIPCRTR` socket
(`mia3-dds.service`, runs once the DSD service shows up in `qrtr-lookup`). The message IDs
come from the Qualcomm `data_system_determination_v01.h` and the strings of the stock
`libril-qc-hal-qmi.so` (read from the untouched `vendor_a`). The DDS is not persistent,
so the service runs on every boot. WDS Bind Subscription is **not** needed.

After that ModemManager connects by itself; a NetworkManager GSM profile with
`ipv4.route-metric 700` keeps Wi-Fi (600) as the default route:

    nmcli con add type gsm ifname '*' con-name nova-data gsm.apn <apn> \
        connection.autoconnect yes ipv4.route-metric 700 ipv6.method ignore

Check with `ping -I qmapmux0.0 1.1.1.1`.

## Lockups: the APSS watchdog (patch 0006, removed)

With the `watchdog@f017000` node (old patch 0006, r9/r10) and systemd holding
`/dev/watchdog` (`RuntimeWatchdogSec=30s`), the phone crashed 3–10 minutes after every boot:
`watchdog0: pretimeout event`, then `hard LOCKUP on cpu 1` (the buddy of CPU0, so
the reported CPU number means nothing), PID 1 spinning in
`kick_all_cpus_sync` (any all-CPU IPI, e.g. `daemon-reload`, a bpf load or an ssh login,
then hangs) and `failed to stop secondary CPUs` even with pseudo-NMI: the CPU is not
running Linux. The bite never resets this SoC. Not the cause: CPU1, BPF JIT, cpuidle,
mobile data/DDS, openclaw (all tried). Blacklisting `qcom_wdt` stopped it: 41 min soak with
`daemon-reload` every 15 s, same `boot_id`, no new pstore file. So the node was dropped
(r11); the SoC has no usable hardware watchdog, and `deploy/system/90-autoreboot.conf`
(lockup/RCU-stall -> panic -> warm reboot, A/B for repeat failures) is the recovery path.

Test pitfalls that cost hours: sshd `PerSourcePenalties` (`crash:90`) refuses a second
login from a client whose earlier session was killed by `timeout`, which looks like a
hang. Judge crashes by `boot_id` and `/var/lib/systemd/pstore`, not by ssh. Exempt the
management host: `PerSourcePenaltyExemptList <ip>` in `sshd_config.d`.

## Next steps

1. Why the APSS watchdog block hangs a CPU when enabled (likely TZ-owned registers).
