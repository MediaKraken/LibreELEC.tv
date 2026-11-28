# SPDX-License-Identifier: GPL-2.0-only
# Copyright (C) 2026-present Team LibreELEC (https://libreelec.tv)

PKG_NAME="libXpresent"
PKG_VERSION="1.0.2"
PKG_SHA256="4e5b21b4812206a4b223013606ae31170502c1043038777a1ef8f70c09d37602"
PKG_LICENSE="MIT AND HPND-sell-variant"
PKG_SITE="https://www.X.org"
PKG_URL="https://xorg.freedesktop.org/archive/individual/lib/${PKG_NAME}-${PKG_VERSION}.tar.xz"
PKG_DEPENDS_TARGET="toolchain xorgproto libX11 libXext libXfixes libXrandr"
PKG_LONGDESC="X Present is a protocol extension designed to interface with the X Present Extension."
PKG_BUILD_FLAGS="-sysroot"

PKG_MESON_OPTS_TARGET="-Ddefault_library=shared"
