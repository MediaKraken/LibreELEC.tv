# SPDX-License-Identifier: GPL-2.0-only
# Copyright (C) 2026-present Team LibreELEC (https://libreelec.tv)

PKG_NAME="mpv"
PKG_VERSION="0.42.0"
PKG_SHA256="bcfebbfa2b65a6d88dc97ea18117831072373e38b5785a2afb874ed4df5070dd"
PKG_LICENSE="GPL-2.0-or-later"
PKG_SITE="https://mpv.io/"
PKG_URL="https://github.com/mpv-player/mpv/archive/v${PKG_VERSION}.tar.gz"
PKG_DEPENDS_TARGET="toolchain alsa ffmpeg libass libdisplay-info libdrm libplacebo lua52"
PKG_DEPENDS_CONFIG="libplacebo"
PKG_LONGDESC="A media player based on MPlayer and mplayer2. It supports a wide variety of video file formats, audio and video codecs, and subtitle types."
PKG_BUILD_FLAGS="-sysroot"

PKG_MESON_OPTS_TARGET="--prefix=/usr \
                        -Dlibarchive=disabled \
                        -Dlua=enabled \
                        -Djavascript=disabled \
                        -Duchardet=disabled \
                        -Drubberband=disabled \
                        -Dlcms2=disabled \
                        -Dvapoursynth=disabled \
                        -Djack=disabled \
                        -Dvulkan=disabled \
                        -Dcaca=disabled \
                        -Dmanpage-build=disabled"

if [ "${DISPLAYSERVER}" = "x11" ]; then
  PKG_DEPENDS_TARGET+=" libX11 libXext libXfixes libXrandr libXScrnSaver libXpresent"
  PKG_MESON_OPTS_TARGET+=" -Dx11=enabled -Dx11-clipboard=enabled -Dwayland=disabled"
else
  # headless/wayland images: the dmabuf-wayland vo lets mpv render into a
  # kiosk compositor (cage) on the GBM/DRM backend
  PKG_DEPENDS_TARGET+=" wayland wayland-protocols libxkbcommon"
  PKG_DEPENDS_CONFIG+=" wayland wayland-protocols"
  PKG_MESON_OPTS_TARGET+=" -Dx11=disabled -Dx11-clipboard=disabled -Dgl=auto -Dwayland=enabled -Ddmabuf-wayland=enabled"
fi

if [ "${OPENGLES_SUPPORT}" = "yes" ]; then
  PKG_DEPENDS_TARGET+=" ${OPENGLES}"
fi

if [ "${OPENGL_SUPPORT}" = "yes" ]; then
  PKG_DEPENDS_TARGET+=" ${OPENGL}"
fi

if [ "${VAAPI_SUPPORT}" = "yes" ]; then
  PKG_DEPENDS_TARGET+=" libva"
  PKG_MESON_OPTS_TARGET+=" -Dvaapi=enabled -Dvaapi-drm=enabled"
else
  PKG_MESON_OPTS_TARGET+=" -Dvaapi=disabled"
fi

if [ "${PULSEAUDIO_SUPPORT}" = "yes" ]; then
  PKG_DEPENDS_TARGET+=" pulseaudio"
  PKG_MESON_OPTS_TARGET+=" -Dpulse=enabled"
else
  PKG_MESON_OPTS_TARGET+=" -Dpulse=disabled"
fi
