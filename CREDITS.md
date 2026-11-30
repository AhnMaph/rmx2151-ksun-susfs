# Credits

| Project / author | Used for |
|---|---|
| [EvilAnsh/android_kernel_realme_salaa](https://github.com/EvilAnsh/android_kernel_realme_salaa) (Ansh) | Stormbreaker-LTS kernel for `salaa`: the `bka-resukisu` base, and the `lineage-23.2-KSUN` branch the KernelSU-Next + SUSFS v2.3.0 integration is ported from |
| [hestudio-community/KernelSU-Next](https://github.com/hestudio-community/KernelSU-Next) | KernelSU-Next `legacy` fork with SUSFS v2.3.0 support for non-GKI kernels (pinned at `1e19a8d`) |
| [KernelSU-Next](https://github.com/KernelSU-Next/KernelSU-Next) | KernelSU-Next and its manager app |
| [KernelSU](https://github.com/tiann/KernelSU) (tiann) | The original KernelSU |
| [simonpunk/susfs4ksu](https://gitlab.com/simonpunk/susfs4ksu) | SUSFS |
| [sidex15/susfs4ksu-module](https://github.com/sidex15/susfs4ksu-module) | SUSFS userspace module; SUSFS kernel patches |
| Naveen | Manual KernelSU hooks for 4.14 (`fs: Import manual ksu hooks`) |
| [Stormbreaker kernel](https://github.com/stormbreaker-project) | Kernel base |
| Realme / Oplus | Original kernel source for RMX2151 |

Patches `0002`–`0010` are cherry-picked unchanged and keep their original authors. Patches `0001`,
`0011`–`0013` are the port to the stock-UI branch (revert of the inline-hook mode, SUSFS v2.3.0 core
files taken from `lineage-23.2-KSUN`, call-site changes with a hand-resolved conflict in
`fs/proc/task_mmu.c`, and the defconfig).
