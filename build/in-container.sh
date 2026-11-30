#!/usr/bin/env bash
# Runs inside the builder image. Inputs: /patches (git am series). Output: /out.
set -euo pipefail

KERNEL_REPO=https://github.com/EvilAnsh/android_kernel_realme_salaa.git
KERNEL_BASE=22276adb098fa4d055d2b0a3f426d9ac4cc496d9   # branch bka-resukisu (stock RUI3, SUSFS v2.2.0)
KSUN_REPO=https://github.com/hestudio-community/KernelSU-Next.git
KSUN_REF=1e19a8dbf5ac59f731113f1a5673f36808bf532f      # branch legacy, SUSFS v2.3.0 glue; reviewed
DEFCONFIG=salaa_defconfig

mkdir -p /src && cd /src
git init -q kernel && cd kernel
git remote add origin "$KERNEL_REPO"
git fetch -q --depth 1 origin "$KERNEL_BASE"
git checkout -q FETCH_HEAD
git am -q /patches/*.patch

# Patch 0013 adds drivers/kernelsu -> ../KernelSU-Next/kernel; KernelSU-Next itself is pinned here.
git clone -q "$KSUN_REPO" KernelSU-Next
git -C KernelSU-Next checkout -q "$KSUN_REF"

{ echo "KERNEL_BASE=$KERNEL_BASE"; echo "KERNEL_HEAD=$(git rev-parse HEAD)"
  echo "KERNEL_VERSION=$(make -s kernelversion)"; echo "KSUN_COMMIT=$(git -C KernelSU-Next rev-parse HEAD)"
  grep SUSFS_VERSION include/linux/susfs.h; } | tee /out/build-info.txt

MAKE_ARGS=(O=out ARCH=arm64 LLVM=1 LLVM_IAS=1 CC=clang LD=ld.lld AR=llvm-ar NM=llvm-nm
  OBJCOPY=llvm-objcopy OBJDUMP=llvm-objdump STRIP=llvm-strip
  CROSS_COMPILE=aarch64-linux-gnu- CROSS_COMPILE_ARM32=arm-linux-gnueabi-
  CONFIG_NO_ERROR_ON_MISMATCH=y KBUILD_BUILD_USER=builder KBUILD_BUILD_HOST=local)

make "${MAKE_ARGS[@]}" "$DEFCONFIG" >/dev/null
grep -E '^(# )?CONFIG_(KSU|KPROBES)[A-Z_]*[= ]' out/.config | tee -a /out/build-info.txt
for want in CONFIG_KSU=y CONFIG_KSU_MANUAL_HOOK=y CONFIG_KSU_SUSFS=y; do
  grep -q "^$want" out/.config || { echo "ERROR: $want missing from .config"; exit 1; }
done

# Image.gz only: the appended-DTB target needs the tree's prebuilt x86-64 dtc_overlay, and the boot
# image keeps its own DTB section (header v2), so only the kernel gets replaced.
set +e
make -j"$(nproc)" "${MAKE_ARGS[@]}" Image.gz > /out/build.log 2>&1
rc=$?
set -e
if [ $rc -ne 0 ] || [ ! -f out/arch/arm64/boot/Image.gz ]; then
  echo "BUILD FAILED (rc=$rc)"; grep -nE 'error:|undefined (symbol|reference)|Error [0-9]' /out/build.log | head -40; exit 1
fi

strings out/vmlinux | grep -m1 'Linux version' | tee -a /out/build-info.txt
echo "KSU_SYMBOLS=$(grep -ci 'ksu_' out/System.map) SUSFS_SYMBOLS=$(grep -ci 'susfs_' out/System.map)" | tee -a /out/build-info.txt
grep -E ' (ksu_handle_setresuid|ksu_handle_execveat|ksu_handle_sys_reboot|susfs_init|susfs_get_enabled_features)$' \
  out/System.map | tee -a /out/build-info.txt

cp out/arch/arm64/boot/Image.gz /out/Image.gz
sha256sum /out/Image.gz | tee -a /out/build-info.txt
echo DONE
