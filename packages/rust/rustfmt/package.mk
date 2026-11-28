# SPDX-License-Identifier: GPL-2.0-only
# Copyright (C) 2026-present Team LibreELEC (https://libreelec.tv)

PKG_NAME="rustfmt"
PKG_VERSION="1.100.0"
# prebuilt host component from the rust distribution (same source/hash as
# the channel-rust-stable manifest for this version)
PKG_SHA256="b62ba6e046a5580c52f24a817101734b73e76ea0724fc6a21d57fba4db345ced"
PKG_LICENSE="MIT OR Apache-2.0"
PKG_SITE="https://static.rust-lang.org/dist"
PKG_LONGDESC="Rust source code formatter (prebuilt host component, required by bindgen)"
PKG_TOOLCHAIN="manual"

# rustfmt is a build-host tool: the triple is the build machine's,
# not the target's (RPi images are cross-built from x86_64)
case "${MACHINE_HARDWARE_NAME}" in
  "arm")
    PKG_URL="${PKG_SITE}/rustfmt-${PKG_VERSION}-arm-unknown-linux-gnueabihf.tar.gz"
    ;;
  "aarch64")
    PKG_URL="${PKG_SITE}/rustfmt-${PKG_VERSION}-aarch64-unknown-linux-gnu.tar.gz"
    ;;
  "x86_64")
    PKG_URL="${PKG_SITE}/rustfmt-${PKG_VERSION}-x86_64-unknown-linux-gnu.tar.gz"
    ;;
esac

makeinstall_host() {
  mkdir -p ${TOOLCHAIN}/bin
  cp -a ${PKG_BUILD}/rustfmt-preview/bin/rustfmt ${TOOLCHAIN}/bin/
}
