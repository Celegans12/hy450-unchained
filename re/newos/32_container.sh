#!/bin/bash
# Create the project's build container exactly as docs/build-container.md describes (minus mesa/rootfs tooling is
# kept too: the recipe is followed verbatim), mounting our working clone at /work.
set -e
cd ~/build/h713
if ! podman container exists h713-build; then
  podman run -d --name h713-build --userns=keep-id -v "$PWD":/work docker.io/library/ubuntu:24.04 sleep infinity
fi
podman exec -u root h713-build apt-get update -qq
podman exec -u root h713-build env DEBIAN_FRONTEND=noninteractive apt-get install -y -qq --no-install-recommends \
  clang lld llvm device-tree-compiler swig flex bison u-boot-tools \
  build-essential bc kmod libssl-dev libelf-dev python3-dev git curl \
  ca-certificates xz-utils cpio rsync libgnutls28-dev uuid-dev \
  libncurses-dev pkg-config libusb-1.0-0-dev libfdt-dev python3-capstone \
  python3-setuptools python3-pyelftools \
  mmdebstrap e2fsprogs zstd \
  meson ninja-build python3-mako python3-yaml python3-packaging \
  libwayland-bin libwayland-dev libfreetype-dev > /dev/null
echo "== base packages done"
podman exec -u root h713-build bash -c '
  curl -fsSL https://apt.llvm.org/llvm-snapshot.gpg.key -o /usr/share/keyrings/llvm.asc
  echo "deb [signed-by=/usr/share/keyrings/llvm.asc] http://apt.llvm.org/noble/ llvm-toolchain-noble-20 main" \
      > /etc/apt/sources.list.d/llvm20.list
  apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq clang-20 lld-20 llvm-20 > /dev/null
  for t in clang ld.lld llvm-objcopy llvm-ar llvm-nm llvm-objdump llvm-readelf llvm-strip; do
      ln -sf /usr/bin/$t-20 /usr/local/bin/$t; done'
podman exec h713-build bash -c 'clang --version | head -1; llvm-objcopy --version | head -2; dtc --version'
