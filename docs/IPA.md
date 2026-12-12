# Mobile data (IPA) bring-up on SM6125

Status: **in progress, not working yet**. The modem control plane works (see
[MODEM.md](MODEM.md)); mobile data needs the IPA data path, which the mainline SM6125
device tree does not describe. This document records everything learned so far.

## Why IPA

The modem is attached and MM has the APN (`gint.b-online.gr`), but there is no real WWAN
netdev: `wwan0` is a dummy used only to satisfy ModemManager. On QRTR the modem exposes an
**`IPA control service`** (service 49, node 0), i.e. the firmware is IPA-based.

Downstream (LineageOS `android_kernel_xiaomi_sm6125`, branch `lineage-18.1`) proves it:
`arch/arm64/boot/dts/qcom/sm6150.dtsi` has

```
ipa_hw: qcom,ipa@1e00000 {
    compatible = "qcom,ipa";
    reg = <0x1e00000 0x34000>, <0x1e04000 0x2c000>;   /* ipa-base, gsi-base */
    interrupts = <0 311 0>, <0 432 0>;                /* ipa-irq, gsi-irq */
    qcom,ipa-hw-ver = <16>;                           /* IPAv4.2 */
    ...
};
```

and SMMU streams `apps_smmu 0x1520` (AP), `0x1521` (WLAN), `0x1522` (UC).

The sm61x5-mainline kernel already ships the IPA driver with
`drivers/net/ipa/data/ipa_data-v4.2.c`, so only the DT node + a compatible are missing.

## Pieces that already exist

| Piece | Where | Notes |
|---|---|---|
| IPA v4.2 driver | `drivers/net/ipa/data/ipa_data-v4.2.c` | same data as SC7180 |
| IPA clock | `clk-smd-rpm.c` `RPM_SMD_IPA_CLK` | SM6125 is in `sm6125_clks[]` |
| IPA firmware | `mlipay.mdt` + `.b00..b07` | in `~/mia3-backup/firmware_mnt.tar` (stock firmware_mnt); installed to `/lib/firmware/qcom/sm6125/xiaomi/laurel/` |
| IPA memory | `sm6125.dtsi` `ipa_fw_mem` @0x57100000 (64K), `ipa_gsi_mem` @0x57110000 (20K) | matches downstream trinket |
| SMP2P modem node | added by patch 0003 (`smp2p-mpss`, smem 435/428, GIC_SPI 70, mbox apcs_glb 14) | patch 0005 adds the `ipa` out/in entries |
| apps_smmu | `sm6125.dtsi` iommu@c600000 | patch 0005 uses streams 0x1520/0x1522 |

## Patches added (in `patches/` and the kernel package overlay)

- **0005-arm64-dts-qcom-sm6125-add-ipa.patch** — adds `smp2p_ipa_1_out/in` under
  `smp2p-mpss` and the `ipa@1e00000` node (compatible `qcom,sm6125-ipa`, reg
  `ipa-reg`/`gsi`, interrupts 311/432 + smp2p in 0/1, `clocks = <&rpmcc RPM_SMD_IPA_CLK>`,
  smem-states, `memory-region = <&ipa_fw_mem>`,
  `firmware-name = "qcom/sm6125/xiaomi/laurel/mlipay.mdt"`), and enables `&ipa` in the
  board DTS.
- **0006-net-ipa-add-sm6125-support.patch** — adds the `qcom,sm6125-ipa` match to
  `ipa_main.c` (→ `ipa_data_v4_2`) and makes interconnects optional in `ipa_power.c`
  (SM6125 has no interconnect providers; `of_icc_bulk_get()` would fail probe).

Note: the DT uses 2 reg entries (`ipa-reg`, `gsi`) matching downstream. The mainline
binding (`Documentation/devicetree/bindings/net/qcom,ipa.yaml`) requires 3
(`ipa-reg`, `ipa-shared`, `gsi`); a binding variant for sm6125 is still needed for
`dtbs_check`/upstream. The driver only reads `ipa-reg` and `gsi`.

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

## Boot failures observed (unresolved)

Every boot.img built with **our kernel** fails to boot; the original install image boots.

| Test | kernel | DTB | initramfs | result |
|---|---|---|---|---|
| full (mkinitfs) | ours | ours (IPA) | rebuilt | no boot |
| kernel-only (mkinitfs) | ours | original | rebuilt | no boot |
| test2 (hand-packed) | ours | original | **original** | no boot |
| install image | original | original | original | boots |

So the DTB/IPA node and the rebuilt initramfs are ruled out; the kernel Image itself is
the suspect. Verified: `Image.gz` is valid gzip, decompresses to a valid ARM64 Image
(`ARMd` magic), header (text_offset/image_size/flags) identical to the original, boot image
layout matches (DTB appended at kernel end).

Current hypothesis under test: **vmlinux BTF built by Ubuntu's pahole breaks boot**
(same incompatibility that made the module BTF invalid). Build 4 disables
`CONFIG_DEBUG_INFO_BTF`. If that still fails, the next suspects are the toolchain
(clang 21 vs the original Alpine clang 23 — clang 22 is available in Ubuntu) and a
possible stale incremental build tree.

No pstore/ramoops log is available (`/sys/fs/pstore` empty), so the failure is only
observable as "device never enumerates on USB".

## Next steps

1. Finish the BTF-disabled build, pack `Image.gz + original DTB + original initramfs`
   (or flash via mkinitfs) and test; if it boots, re-enable the IPA DTB and `modprobe ipa`.
2. If it still fails: clean rebuild (`make clean`), then try clang 22 or GCC
   (`CROSS_COMPILE=aarch64-linux-gnu-`).
3. Once the kernel boots: `modprobe ipa`, check `dmesg` for "IPA driver initialized",
   expect `rmnet_ipa0`/`rmnet*` netdevs, then remove the dummy `wwan0` workaround and let
   ModemManager use the real net port for data.
4. Polish for upstream: 3-entry reg variant or binding change, `qcom,gsi-loader`,
   interconnect description, and DTS patch cleanup.
