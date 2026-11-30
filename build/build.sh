#!/usr/bin/env bash
# Build the RMX2151 (salaa) stock Realme UI 3 kernel with KernelSU-Next (manual hooks) + SUSFS v2.3.0.
#
# usage: build/build.sh [OUT_DIR]          (default OUT_DIR: ./out)
#
# Runs everything inside Docker. Produces OUT_DIR/Image.gz and OUT_DIR/build-info.txt.
# Turn Image.gz into a flashable boot.img with tools/repack_boot_v2.py (see README).
set -euo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
OUT=$(mkdir -p "${1:-$ROOT/out}" && cd "${1:-$ROOT/out}" && pwd)
IMAGE=rmx2151-ksun-builder:1

docker build -q -t "$IMAGE" "$ROOT/build" >/dev/null
docker run --rm \
  -v "$ROOT/patches/kernel:/patches:ro" \
  -v "$ROOT/build/in-container.sh:/in-container.sh:ro" \
  -v "$OUT:/out" \
  "$IMAGE" bash /in-container.sh
