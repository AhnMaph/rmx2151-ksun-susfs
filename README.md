# KernelSU-Next + SUSFS v2.3.0 for Realme 7 (RMX2151) on stock Realme UI 3

A non-GKI 4.14 kernel for the Realme 7 (`salaa`, MediaTek Helio G95) that runs **KernelSU-Next with
manual hooks and SUSFS v2.3.0** on the **stock Realme UI 3** firmware, plus a small module that fixes
the physical touchscreen under this custom kernel.

> **Status: experimental.** Tested on one RMX2151 (firmware F.11, Tianma touch panel). Boots, root
> works, the KernelSU-Next manager talks to SUSFS. Long-term stability is not yet proven.

## What's here

| Path | What it is |
|---|---|
| `patches/kernel/` | 13 patches on top of [`EvilAnsh/android_kernel_realme_salaa`](https://github.com/EvilAnsh/android_kernel_realme_salaa) `bka-resukisu` @ `22276adb` |
| `build/` | Docker-based build (`build.sh`) that fetches the base, applies the patches and builds `Image.gz` |
| `tools/repack_boot_v2.py` | Swaps the kernel inside a boot image (header v2), keeping ramdisk, DTB, cmdline and AVB footer |
| `module/rmx2151_tp_fw_fix/` | KernelSU module that makes the physical touchscreen work with this kernel |
| `docs/NOTES.md` | Why it is built this way, what failed before, known limits |

Prebuilt files (`boot.img`, `Image.gz`, module zip) are published as **GitHub Release assets**, not
in git. Check them against `SHA256SUMS` in the release.

## Result

| | |
|---|---|
| Kernel | `4.14.366-Stormbreaker-LTS` (stock Realme UI 3 base) |
| Root | KernelSU-Next, [hestudio-community fork](https://github.com/hestudio-community/KernelSU-Next) `legacy` @ `1e19a8d`, manual hooks |
| Manager | Official **KernelSU-Next v3.4.2** (`KernelSU_Next_v3.4.2_33355-release.apk`, not the "spoofed" build) |
| Hiding | SUSFS v2.3.0 in the kernel, configured with the [susfs4ksu module](https://github.com/sidex15/susfs4ksu-module) |

## Compatibility

- **Device:** RMX2151 only. Other `salaa` variants (RMX2153/2155/2163, Narzo 20 Pro, Narzo 30 4G)
  share the kernel source but are **untested**.
- **Firmware:** tested on stock Realme UI 3, F.11. The prebuilt `boot.img` contains the **F.11 stock
  ramdisk**. On any other firmware build, make your own boot image from your stock `boot.img`
  (see [Build](#build-from-source)).
- **Not for** LineageOS or other custom ROMs: use the upstream `lineage-23.2-KSUN` branch instead.
- **Bootloader must be unlocked.** The AVB hash in the repacked image is stale; an unlocked
  bootloader does not enforce it.

## Install

1. **Back up your current boot partition** and keep a stock `boot.img` for your exact firmware.
   If you came from APatch, its boot image contains your superkey: keep that backup private.
2. Uninstall other root managers (APatch, Magisk, other KernelSU forks).
3. Flash:
   ```bash
   adb reboot bootloader
   fastboot flash boot boot_ksun_susfs_RMX2151_F11.img
   fastboot reboot
   ```
4. Install the **KernelSU-Next v3.4.2** manager. The home screen should show "Working" and SUSFS v2.3.0.
5. Install `rmx2151_tp_fw_fix-v3.zip` from the manager's Modules page and reboot. Without it the
   **physical touchscreen does not respond** (adb/scrcpy input still works). See below.
6. Optional: install the susfs4ksu module and configure what to hide. SUSFS hides nothing until
   it is configured.

**Roll back** at any time by flashing your backup: `fastboot flash boot <your-backup>.img`.

## Touch fix

This kernel's Novatek NT36672C driver is older than the stock one and cannot read the F.11 touch
firmware files, which carry an 80-byte Oplus `FwUp` header and a trailing signature. The chip is
left on the kernel's built-in fallback firmware and reports no touches.

At every boot the module takes **your phone's own** stock firmware from `/odm/firmware/tp/20682/`,
extracts the raw payload once (cached in the module folder), bind-mounts it over the original and
asks the driver to reload. Touch returns roughly 18 s into boot, before the lock screen.

- Nothing is written to `/odm`; the firmware goes into the touch chip's RAM, never its flash.
  Removing the module undoes it.
- No Realme firmware is redistributed in this repo.
- Only the **Tianma** panel has been tested. The module tries every `FW_NT36672C_*.bin` with a
  `FwUp` header, so BOE/JDI panels may work too. Check `last.log` in the module folder.

## Build from source

Requirements: Docker (or Colima) and ~25 GB free disk. A full build takes 15–30 minutes; the final
LTO link alone needs ~8 GB RAM.

```bash
build/build.sh out
```

Then put the new kernel into **your own stock boot image** for the firmware you run:

```bash
python3 tools/repack_boot_v2.py --selftest stock_boot.img
```

```bash
python3 tools/repack_boot_v2.py stock_boot.img out/Image.gz boot_ksun_susfs.img
```

The self-test rebuilds the image from its own parts and must report `identical=True` before you
trust the repack.

## Credits

See [CREDITS.md](CREDITS.md). This work is mostly integration: the kernel, KernelSU-Next, the fork
and SUSFS are other people's work.

## License

Everything in this repository is licensed under the **GNU General Public License v2.0**
([LICENSE](LICENSE)). The kernel patches are derived from the Linux kernel and are GPL-2.0-only;
each patch keeps its original author.

## Disclaimer

Flashing a custom kernel can leave your phone unbootable or erase data. You do this at your own
risk. Keep a stock boot image and know how to use fastboot before you start.
