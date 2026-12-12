# Kernel / DTS patches

These are the deltas the author's build carried on top of `linux-nura-qcom-sm61x5`.
They should be rebased on every kernel bump and eventually sent upstream where generic.

## Device-tree patches (target: sm61x5-mainline)

1. **WCN3990 Wi-Fi** — enable the integrated Wi-Fi node, regulators and calibration path.
2. **CDSP** — compute DSP remoteproc node and firmware path.
3. **MPSS** — modem remoteproc node and firmware path.
4. **ath regdomain** — force the GR regdomain (5 GHz; see 5GHZ.md).
5. **IPA** — `ipa@1e00000` (IPAv4.2) + `ipa` SMP2P entries in the DTS; mobile data.
6. **IPA driver** — `qcom,sm6125-ipa` compatible (IPA v4.2 data) and optional
   interconnects. See [docs/IPA.md](../docs/IPA.md); the kernel image built with these
   patches has not booted yet, so 0005/0006 are **work in progress**.

## `k7.dtb` is not a source file

The author's release ships a prebuilt `k7.dtb` with raw phandles. Do **not** vendor the
decompiled DTB: phandles change on every kernel build. Keep the source as a DTS patch and
generate the DTB during the build.

## 5 GHz / board file (root cause found 2026-11-25)

The board data sets the EEPROM regulatory domain to **CN**:

```
ath: EEPROM regdomain: 0x809c
ath: country maps to regdmn code: 0x52
ath: Country alpha2 being used: CN
```

`iw reg get` shows `phy#3 country CN: DFS-FCC`. CN allows 5150–5350 (ch 36–64) and
5725–5850 (ch 149–165), but **disables 5470–5725 (ch 100–140)**. The router's 5 GHz
network is on channel 100–140, so the device never sees it. `iw reg set GR` changes only
the global domain; the self-managed ath10k phy stays CN.

Options:

1. **Router side (immediate):** set 5 GHz to channel 36–48 (or 149–165). No device change.
2. **Fork side (implemented):** `0004-ath-force-gr-regdomain.patch` rewrites the exact CN
   value to GR/ETSI in `ath_regd_init()`.

Board-data edits are **not** sufficient: the firmware reports `hw_eeprom_rd` over WMI and
ath10k uses that value (`ar->hw_eeprom_rd`), ignoring the country bytes we changed in
`bdwlan.bin` and `board-2.bin` in the 2026-11-25 test. The driver patch is the reliable
place to override it.

The patch is intentionally narrow: only `0x809c` (this firmware's CN value) becomes
`0x812c` (GR). It does not change behaviour for other devices.

**Verified 2026-11-25:** after installing the patched `ath.ko` (zstd-compressed as
`ath.ko.zst`), `phy#7` reports `country GR: DFS-ETSI` and the 5500 MHz (channel 100) AP is
visible. Build/install details and the vermagic gotcha are in
[docs/5GHZ.md](../docs/5GHZ.md).

`ath10k_snoc: chan info: invalid frequency 0 (idx 41 out of bounds)` is unrelated noise.

## Files

```
series
0001-arm64-dts-qcom-sm6125-add-wcn3990-wifi.patch
0002-arm64-dts-qcom-sm6125-enable-cdsp.patch
0003-arm64-dts-qcom-sm6125-enable-mpss-for-wifi.patch
0004-ath-force-gr-regdomain.patch
```

`0001`–`0003` are vendored unmodified from `philipplinux/mia3-postmarketos` commit
`d8ccf17` (`pmaports/linux-nura-qcom-sm61x5/`). `0004` is original to this fork.

## Applying

```sh
scripts/apply-patches.sh /path/to/linux
```

The script uses GNU `patch` with `--fuzz=3`. The series is **not** `git am` clean: patch
0002/0003 overlap with context added by 0001 and need fuzz 1. This matches what abuild does
in the real package build.
