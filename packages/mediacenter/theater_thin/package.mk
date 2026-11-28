# SPDX-License-Identifier: GPL-2.0-only
# Copyright (C) 2026-present Team LibreELEC (https://libreelec.tv)

PKG_NAME="theater_thin"
PKG_VERSION="local"
PKG_SHA256=""
PKG_LICENSE="GPL-3.0-only"
PKG_SITE="https://github.com/MediaKraken/MediaKraken"
# Built from the local MediaKraken checkout, no download (PKG_URL empty)
PKG_URL=""
# bindgen-cli + rustfmt (host): aws-lc-sys has no pregenerated bindings
# for the custom *-libreelec-linux-gnu triples, so its build script invokes
# an external `bindgen` (which in turn needs `rustfmt` on PATH)
PKG_DEPENDS_TARGET="toolchain cargo:host bindgen-cli:host rustfmt:host mpv cage"
PKG_LONGDESC="Theater Thin is a headless media theater client that supervises a cage Wayland kiosk running mpv and exposes a local HTTP API."
PKG_TOOLCHAIN="manual"

# local checkout to build from
MEDIAKRAKEN_DIR="/home/metaman/repositories/MediaKraken"

# hash the local sources into the package stamp so that local edits
# trigger a clean/rebuild (target/ build artifacts are excluded)
PKG_NEED_UNPACK="${MEDIAKRAKEN_DIR}/src_app/Cargo.toml \
${MEDIAKRAKEN_DIR}/src_app/Cargo.lock \
${MEDIAKRAKEN_DIR}/src_app/.cargo \
${MEDIAKRAKEN_DIR}/src_app/theater_thin/Cargo.toml \
${MEDIAKRAKEN_DIR}/src_app/theater_thin/src"

unpack() {
  # copy the local MediaKraken workspace (minus git metadata and cargo artifacts)
  mkdir -p ${PKG_BUILD}
  tar -C "${MEDIAKRAKEN_DIR}" --exclude='.git' --exclude='target' \
    -cf - src_app | tar -C ${PKG_BUILD} -xf -
}

make_target() {
  cd ${PKG_BUILD}/src_app/theater_thin
  # LE exports CMAKE as a full command line with arguments
  # ("cmake -DCMAKE_TOOLCHAIN_FILE=... -DCMAKE_INSTALL_PREFIX=/usr"), but
  # cargo build scripts (e.g. aws-lc-sys) treat $CMAKE as the cmake binary
  # path and read $CMAKE_TOOLCHAIN_FILE for cross builds. Split them up.
  export CMAKE="${TOOLCHAIN}/bin/cmake"
  export CMAKE_TOOLCHAIN_FILE="${CMAKE_CONF}"
  cargo build \
    --target ${TARGET_NAME} \
    --release
}

makeinstall_target() {
  mkdir -p ${INSTALL}/usr/bin
  cp ${PKG_BUILD}/.${TARGET_NAME}/target/${TARGET_NAME}/release/theater_thin ${INSTALL}/usr/bin
}

post_install() {
  mkdir -p ${INSTALL}/usr/lib/systemd/system
    cp ${PKG_DIR}/system.d/theater_thin.target ${INSTALL}/usr/lib/systemd/system
    cp ${PKG_DIR}/system.d/theater_thin.service ${INSTALL}/usr/lib/systemd/system
  enable_service theater_thin.target
  enable_service theater_thin.service
}
