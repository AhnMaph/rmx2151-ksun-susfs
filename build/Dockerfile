FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update -qq \
 && apt-get install -y -qq --no-install-recommends \
      build-essential bc bison flex libssl-dev libelf-dev git zip unzip cpio kmod \
      python3 ca-certificates curl clang lld llvm \
      binutils-arm-linux-gnueabi binutils-aarch64-linux-gnu \
 && rm -rf /var/lib/apt/lists/* \
 && git config --system user.email builder@local \
 && git config --system user.name builder \
 && git config --system safe.directory '*'
