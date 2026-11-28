# Building the theater_kiosk image (theater_thin)

How to build the headless LibreELEC image that carries the MediaKraken
`theater_thin` stack (`cage -- mpv --vo=dmabuf-wayland`), including
cross-compiling to the RPi 5 and producing a bootable USB image.

All commands run from this repo root: `cd ~/repositories/LibreELEC.tv`

## Prerequisites

- Host build dependencies installed once; verify with `./tools/checkdeps`
  (the extra ones that were missing on the build host:
  `rdfind libparse-yapp-perl gperf xsltproc gawk patchutils bc lzop`).
- Network access to the kellnr cargo registry
  (`sparse+http://mkdevkellnrapi.mediakraken.media:8000/...`) — the
  `theater_thin` cargo build reaches it via the `src_app/.cargo/config`
  that ships with the local source.
- Network access to `github.com` (host tools: `bindgen-cli` source, most
  other package sources) and `static.rust-lang.org` (prebuilt `rustfmt`
  host component).
- ~50–100 GB free disk per target: every PROJECT/DEVICE/ARCH combo gets its
  own `build.LibreELEC-<DEVICE>.<ARCH>-13.0-devel/` directory.

## Build targets

| Target | Command | Output image |
|---|---|---|
| x86_64 dev / kiosk (OpenGLES, headless) | `PROJECT=Generic DEVICE=OpenGLES ARCH=x86_64 ./scripts/image mkimage` | `target/LibreELEC-OpenGLES.x86_64-13.0-devel-*.img.gz` |
| RPi 5 (real target) | `PROJECT=RPi DEVICE=RPi5 ARCH=aarch64 ./scripts/image mkimage` | `target/LibreELEC-RPi5.aarch64-13.0-devel-*.img.gz` |
| RPi 4 | same with `DEVICE=RPi4` | `target/LibreELEC-RPi4.aarch64-13.0-devel-*.img.gz` |

Packages only (no image — much faster, for validating package changes):

```
PROJECT=RPi DEVICE=RPi5 ARCH=aarch64 ./scripts/build_mt cage mpv theater_thin
```

`./scripts/build_mt <pkg>` is the sanctioned package-level build entry
point; a full `./scripts/image` run is only done when an image is actually
needed. `./tools/pkgcheck <pkg>` is the quick sanity check.

## Cross-compile to arm64 (RPi 5)

One command — the build system bootstraps the `aarch64-linux-gnu` cross
toolchain and cross-compiles everything, including `theater_thin`
(cargo `--target aarch64-unknown-linux-gnu`), with no per-package changes:

```
PROJECT=RPi DEVICE=RPi5 ARCH=aarch64 ./scripts/image mkimage
```

First run in a fresh build dir is a full bootstrap (toolchain, then kernel
7.3.4, firmware, userland, mpv with wayland + dmabuf-wayland, cage,
theater_thin). Expect it to be the long build — don't run it in parallel
with another target's bootstrap.

## Artifacts

- Bootable image: `target/LibreELEC-<DEVICE>.<ARCH>-13.0-devel-<date>-<git>.img.gz`
  (plus a `.img.gz.sha256` next to it).
- `./scripts/image release` additionally produces
  `RELEASE/LibreELEC-....tar` containing `SYSTEM`/`KERNEL`/boot files —
  that's for incremental updates, not for a first install.
- Build dirs (`build.LibreELEC-*`) are ~10–30 GB each and safe to delete
  when switching targets.

## Flash to USB (bootable — there is no install step)

The image *is* the OS: one raw disk (FAT boot + squashfs SYSTEM + ext4
STORAGE). Write it to an 8 GB+ USB stick, plug it in, it boots:

```
gunzip LibreELEC-RPi5.aarch64-13.0-devel-*.img.gz
sudo dd if=LibreELEC-RPi5.aarch64-13.0-devel-*.img of=/dev/sdX bs=4M status=progress conv=fsync
sync
```

Or point Raspberry Pi Imager / balenaEtcher at the `.img.gz` directly.
On the build host (no sudo/dd target available) copy the `.img.gz` to a
machine that has the stick.

On boot, `theater_thin.service` (systemd, `Restart=always`) supervises
`cage -- mpv --vo=dmabuf-wayland` on the DRM/GBM device; audio is ALSA
HDMI (`ALSA:hdmi:CARD=vc4hdmi`).

## Device wiring (already in this tree)

- `projects/RPi/devices/RPi5/options` and `projects/RPi/devices/RPi4/options`:
  `MEDIACENTER="no"` + `ADDITIONAL_PACKAGES+=" theater_thin"`.
- `projects/Generic/devices/OpenGLES/options`: same, for the x86 kiosk box.
- `projects/Generic/devices/x11/options`: stock Kodi/X11 — **not** a theater
  target (Xorg owns DRM there, so cage can't run). The mpv package keeps its
  X11 branch for that image.

## theater_thin local-source build

- Package: `packages/mediacenter/theater_thin/package.mk`. It builds from
  the local MediaKraken checkout (`MEDIAKRAKEN_DIR`, default
  `~/repositories/MediaKraken`) — no tarball, no GitHub pin.
- Mechanism: `PKG_URL=""` (no fetch) + an `unpack()` hook that tar-copies
  `src_app/` (excluding `.git/` and `target/`) into the build dir.
  `PKG_NEED_UNPACK` lists the local source paths and gets hashed into the
  package deep stamp, so editing the MediaKraken sources automatically
  triggers a clean rebuild of the package.
- `cage` itself comes from the upstream package
  `packages/addons/addon-depends/externalhelper-depends/cage/package.mk`
  (0.3.1).
- Host deps `bindgen-cli:host` + `rustfmt:host` (both install into
  `${TOOLCHAIN}/bin`): the `reqwest -> rustls -> aws-lc-sys` chain has no
  pregenerated bindings for the custom `*-libreelec-linux-gnu` triples, so
  its build script shells out to an external `bindgen` (>= 0.69.5), which
  invokes `rustfmt` on PATH.
  - `bindgen-cli` (0.73.2) is an upstream LE package, built from crates.io.
  - `packages/rust/rustfmt/package.mk` (local) is the prebuilt rustfmt host
    component from the rust distribution (hash pinned against the
    `channel-rust-stable.toml` manifest; host triple follows the build
    machine, same pattern as `rust-std-snapshot`), so no rustup install on
    the build host is needed.
- `make_target()` exports `CMAKE=${TOOLCHAIN}/bin/cmake` and
  `CMAKE_TOOLCHAIN_FILE=${CMAKE_CONF}`: LE exports `CMAKE` as a full command
  line, but cargo build scripts (aws-lc-sys) need the bare binary path plus
  the cross toolchain file to build the C library for the target triple.

## Source fetching quirk (linuxtv.org bot wall)

`linuxtv.org` sits behind an Anubis proof-of-work bot wall, so `curl`
fetches return an HTML challenge page and fail checksum (e.g.
`v4l-utils-1.32.0.tar.xz`), and the `sources.libreelec.tv` mirror may not
carry the version. Workaround — pre-seed the source cache with a
byte-identical copy (Debian's `pool/main/v/v4l-utils/v4l-utils_1.32.0.orig.tar.xz`
is the exact upstream tarball, sha256 `6828828a…`):

```
mkdir -p sources/v4l-utils
cp v4l-utils-1.32.0.tar.xz sources/v4l-utils/
echo "https://linuxtv.org/downloads/v4l-utils/v4l-utils-1.32.0.tar.xz" \
  > sources/v4l-utils/v4l-utils-1.32.0.tar.xz.url
echo "6828828a17775526eb93fb258a9294d1d1073d633c344dd71ecd4e7a1ffb7dfc" \
  > sources/v4l-utils/v4l-utils-1.32.0.tar.xz.sha256
```

`scripts/get_archive` treats a package as downloaded when the file *and*
its `.url` + `.sha256` stamps are present with a matching hash, so no
`package.mk` change is needed.

## House rules

- Package-level validation only (`build_mt`); full image builds are
  triggered deliberately.
- Tree is under git with uncommitted local work — nothing gets pushed.
- `packages/linux/patches/default/linux-999.21-intel_idle-Disable-C6N-and-C6S-on-Bay-Trail.patch`
  is a local kernel patch (Bay Trail x86 kiosk box), rebased for kernel
  7.3.4. Keep it only if that x86 box really is Bay Trail.
