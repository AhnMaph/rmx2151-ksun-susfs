# Notes

## Why this combination

| Option | Outcome |
|---|---|
| Upstream `lineage-23.2-KSUN` (KernelSU-Next + SUSFS v2.3.0) | For LineageOS 23.2 only; not for stock Realme UI |
| `bka-resukisu` + BakaSU + SUSFS v2.2.0 (inline hooks) | Kernel boots and idles fine, but **opening the manager hard-crashes the phone within ~50 ms** (AP watchdog reset). BakaSU documents SUSFS mode as unsupported on non-GKI kernels. The likely cause is the NULL dereference in `susfs_get_enabled_features()`, fixed upstream in patch `0009` |
| Official KernelSU-Next `legacy` | Works on non-GKI, but has **no SUSFS support at all** |
| **This repo:** `bka-resukisu` + manual hooks + full SUSFS v2.3.0 + hestudio fork | Reproduces the upstream author's tested KSUN combination on the stock-UI branch. Manager opens with no crash and queries SUSFS successfully |

Why full v2.3.0 instead of v2.2.0 plus fixes: the hestudio fork's SUSFS glue is written for v2.3.0.
Pairing it with v2.2.0 would repeat the kind of version mismatch that broke the BakaSU build.

## How the port was made

1. Start from `bka-resukisu` @ `22276adb` (stock RUI3 defconfig, SUSFS v2.2.0, inline hooks).
2. Revert the SUSFS inline-hook mode (`0001`) and cherry-pick the manual hooks (`0002`, `0003`).
3. Cherry-pick the SUSFS fixes that apply cleanly (`0004`–`0010`).
4. The v2.3.0 refactor (`cf1fd5e`) and the OPEN_REDIRECT leak/deadlock fix (`9a05e90`) conflict on
   this branch, so the three self-contained SUSFS files (`fs/susfs.c`, `include/linux/susfs.h`,
   `include/linux/susfs_def.h`) are taken whole from `lineage-23.2-KSUN` (`0011`), and their
   call-site changes are applied separately (`0012`). One conflict in `fs/proc/task_mmu.c` was
   resolved by hand.
5. Defconfig: `CONFIG_KSU_MANUAL_HOOK=y`, remove BakaSU-only options, wire `drivers/kernelsu` (`0013`).

The upstream builder workflow fetches KernelSU-Next through a script in a personal gist. This build
does the same wiring itself and pins the fork to a reviewed commit instead.

The patch series applied to `22276adb` produces exactly the source tree that was built and tested
(same git tree hash).

## Verification done

- Build: 0 errors, no undefined symbols. 256 KernelSU and 62 SUSFS symbols in `System.map`.
- `repack_boot_v2.py --selftest` on the stock boot image: byte-identical rebuild.
- On device: 5+ minutes idle, then the KernelSU-Next manager opened with no reboot; manager log
  shows SUSFS support, version and variant queries succeeding. The `Error: Unsupported` line for
  "metamodule" is an optional feature and expected.
- Touch: with the module, `dmesg` shows the driver loading the stripped firmware and touch works
  physically after reboot.

## Known limits

- Tested for about 20 minutes on one phone. Watch for random reboots.
- The hestudio fork is small (no stars at the time) and 16 commits behind official `legacy`.
- Crash logs on this phone (`db.fatal.*.KE`) are in MediaTek's encrypted AEE format; if the kernel
  panics, the bootloader log in `expdb` only shows the reset reason, not a stack trace.
- The prebuilt boot image carries the F.11 stock ramdisk.
