#!/bin/bash
# Builds the Linux packages of the XScopes Interface from one AppDir:
#   XScopes-Interface-<version>-x86_64.AppImage   any distribution (glibc of the build host or newer)
#   xscopes-qt_<version>-1_amd64.deb              Debian, Ubuntu and derivatives (/opt/xscopes-qt)
#
#   packaging/linux/build-linux.sh [--dirty]
#
# Release packages are built on the oldest distribution they must run on: build-in-docker.sh
# runs this in an Ubuntu 22.04 container (glibc 2.34+). Without --dirty the tree must be clean
# and the packages are built from HEAD (git archive); --dirty takes the working tree's tracked
# files as they are, for test builds.
#
# Environment (defaults in brackets):
#   QTDIR            Qt kit                                   [~/Qt/6.12.0/gcc_64]
#   QT_DOCS          Qt documentation root, for the Qt notices [<QTDIR>/../../Docs]
#   LINUXDEPLOY_DIR  linuxdeploy and its Qt plugin (AppImages) [~/tools]
#   WORK             build folder, wiped first                 [~/build/xscopes-linux]
#   OUT              where the packages go                     [<WORK>/dist]
#   DEB_MAINTAINER   the .deb's Maintainer field   [Gabotronics <info@gabotronics.com>]
set -euo pipefail

DIRTY=0
case "${1:-}" in
    --dirty) DIRTY=1 ;;
    "") ;;
    *) echo "usage: $0 [--dirty]" >&2; exit 2 ;;
esac

HERE="$(cd "$(dirname "$0")" && pwd)"
REPO="$(cd "$HERE/../.." && pwd)"
QTDIR="${QTDIR:-$HOME/Qt/6.12.0/gcc_64}"
QT_DOCS="${QT_DOCS:-$(dirname "$(dirname "$QTDIR")")/Docs}"
TOOLS="${LINUXDEPLOY_DIR:-$HOME/tools}"
WORK="${WORK:-$HOME/build/xscopes-linux}"
OUT="${OUT:-$WORK/dist}"
DEB_MAINTAINER="${DEB_MAINTAINER:-Gabotronics <info@gabotronics.com>}"
PYTHON="${PYTHON:-python3}"

VERSION="$(sed -n 's/^VERSION *= *//p' "$REPO/XprotolabInterface.pro" | tr -d '\r')"
QTVER="$("$QTDIR/bin/qmake" -query QT_VERSION)"
APPIMAGE="XScopes-Interface-$VERSION-x86_64.AppImage"
DEB="xscopes-qt_$VERSION-1_amd64.deb"
# The Windows checkout this may run from has another owner and CRLF files (core.autocrlf=true in
# its own config): `status` compares with autocrlf, `archive` must not convert (the repository's
# LF text; a CRLF udev rule or desktop file does not work)
GIT=(git -C "$REPO" -c "safe.directory=*" --no-optional-locks)

echo "XScopes Interface $VERSION, Qt $QTVER, glibc $(ldd --version | head -1 | grep -o '[0-9.]*$')"
for f in "$TOOLS/linuxdeploy-x86_64.AppImage" "$TOOLS/linuxdeploy-plugin-qt-x86_64.AppImage"; do
    [ -x "$f" ] || { echo "ERROR: $f is missing (see packaging/README.md)" >&2; exit 1; }
done
[ -d "$QT_DOCS/Qt-$QTVER/qtcore" ] || {
    echo "ERROR: no Qt $QTVER documentation under $QT_DOCS (its attribution pages give the Qt notices)" >&2
    exit 1; }

# --- 1. source -------------------------------------------------------------------------------
if [ $DIRTY = 0 ] && [ -n "$("${GIT[@]}" -c core.autocrlf=true status --porcelain)" ]; then
    echo "ERROR: the working tree has changes; commit them, or pass --dirty for a test build" >&2
    "${GIT[@]}" -c core.autocrlf=true status --short >&2
    exit 1
fi
COMMIT="$("${GIT[@]}" rev-parse --short HEAD)"
[ $DIRTY = 1 ] && COMMIT="$COMMIT+dirty"
echo "[1/5] Source: $COMMIT"
rm -rf "$WORK"
mkdir -p "$WORK/src" "$WORK/build" "$OUT"
if [ $DIRTY = 1 ]; then
    (cd "$REPO" && "${GIT[@]}" ls-files -z | tar --null -T - -cf -) | tar -x -C "$WORK/src"
else
    "${GIT[@]}" -c core.autocrlf=false archive HEAD | tar -x -C "$WORK/src"
fi
# A --dirty tree from a Windows checkout has CRLF text: the files that go into the packages as
# text get LF (lf <src> <dst> [mode])
lf() { install -Dm"${3:-644}" /dev/null "$2" && sed 's/\r$//' "$1" > "$2"; }
PKG="$WORK/src/packaging/linux"

# --- 2. build --------------------------------------------------------------------------------
echo "[2/5] Building"
(cd "$WORK/build" &&
    "$QTDIR/bin/qmake" "$WORK/src/XprotolabInterface.pro" CONFIG+=release > qmake.log 2>&1 &&
    make -j"$(nproc)" > make.log 2>&1) || { tail -30 "$WORK/build/make.log" >&2; exit 1; }

# --- 3. AppDir -------------------------------------------------------------------------------
echo "[3/5] AppDir"
APPDIR="$WORK/AppDir"
DOC="$APPDIR/usr/share/doc/xscopes-qt"
install -Dm755 "$WORK/build/xscope" "$APPDIR/usr/bin/xscope"
for s in 16 24 32 48 64 256; do
    install -Dm644 "$WORK/src/Bitmaps/GT-icon$s.png" "$APPDIR/usr/share/icons/hicolor/${s}x$s/apps/xscopes-qt.png"
done
lf "$WORK/src/extra/linux/64-xscope.rules" "$APPDIR/usr/lib/udev/rules.d/64-xscope.rules"
# The licences (licenses/README.md, packaging checklist), as next to the Windows xscope.exe
lf "$WORK/src/gpl.txt" "$DOC/gpl.txt"
for f in "$WORK/src/licenses/"*; do lf "$f" "$DOC/licenses/$(basename "$f")"; done
for f in COPYING AUTHORS PATCHES.md; do
    lf "$WORK/src/third_party/dfu-programmer/$f" "$DOC/licenses/dfu-programmer/$f"
done
"$PYTHON" -I "$WORK/src/packaging/windows/qt-third-party.py" --platform linux \
    --version "$QTVER" --docs "$QT_DOCS" --out "$DOC/licenses/Qt-third-party.txt"
sed -e 's/\r$//' -e "s/@VERSION@/$VERSION/g" -e "s/@QTVER@/$QTVER/g" "$PKG/ReadMe.txt" > "$DOC/ReadMe.txt"

# Qt and its ICU are bundled, and the few X11 helper libraries Qt's xcb plugin needs that some
# desktops lack (xcb-util family, MIT). Everything a desktop has anyway stays the system's:
# GLib, D-Bus, systemd/udev, compression, Kerberos/crypto, libxcb and libxkbcommon themselves.
# libusb is never bundled (AppImage's own exclude list): the system's matches its kernel/udev.
EXCLUDE=(
    'libglib-2.0.so*' 'libgobject-2.0.so*' 'libgio-2.0.so*' 'libgmodule-2.0.so*' 'libgthread-2.0.so*'
    'libdbus-1.so*' 'libsystemd.so*' 'libudev.so*' 'libselinux.so*' 'libmount.so*' 'libblkid.so*'
    'libffi.so*' 'libpcre.so*' 'libpcre2-8.so*' 'libzstd.so*' 'liblz4.so*' 'liblzma.so*' 'libbz2.so*' 'libbrotli*.so*'
    'libpng16.so*' 'libbsd.so*' 'libmd.so*' 'libcap.so*' 'libgcrypt.so*' 'libgpg-error.so*'
    'libkrb5.so*' 'libkrb5support.so*' 'libk5crypto.so*' 'libgssapi_krb5.so*' 'libkeyutils.so*'
    'libcom_err.so*' 'libXau.so*' 'libXdmcp.so*' 'libxkbcommon.so*'
    'libxcb-glx.so*' 'libxcb-render.so*' 'libxcb-shm.so*' 'libxcb-sync.so*' 'libxcb-xfixes.so*'
    'libxcb-xkb.so*' 'libxcb-randr.so*' 'libxcb-shape.so*' 'libxcb-xinerama.so*' 'libxcb-xinput.so*'
)
args=()
for e in "${EXCLUDE[@]}"; do args+=(--exclude-library "$e"); done
export APPIMAGE_EXTRACT_AND_RUN=1 QMAKE="$QTDIR/bin/qmake" LD_LIBRARY_PATH="$QTDIR/lib"
# linuxdeploy installs the desktop file (in usr/share/applications and the AppDir root), the 256 px
# icon and the AppRun, from the exported source with LF endings
mkdir -p "$WORK/deploy"
lf "$PKG/xscopes-qt.desktop" "$WORK/deploy/xscopes-qt.desktop"
lf "$PKG/AppRun" "$WORK/deploy/AppRun" 755
cp "$WORK/src/Bitmaps/GT-icon256.png" "$WORK/deploy/xscopes-qt.png"
"$TOOLS/linuxdeploy-x86_64.AppImage" --appdir "$APPDIR" \
    -d "$WORK/deploy/xscopes-qt.desktop" -i "$WORK/deploy/xscopes-qt.png" \
    --custom-apprun "$WORK/deploy/AppRun" "${args[@]}" --plugin qt > "$WORK/linuxdeploy.log" 2>&1 ||
    { tail -30 "$WORK/linuxdeploy.log" >&2; exit 1; }
# The Qt plugin deploys its plugins' dependencies without the exclude list: take them out again,
# with the per-package doc folders linuxdeploy copied (the licences are collected below)
for e in "${EXCLUDE[@]}"; do
    # shellcheck disable=SC2086  # $e is a glob
    rm -f "$APPDIR"/usr/lib/$e
done
find "$APPDIR/usr/share/doc" -mindepth 1 -maxdepth 1 ! -name xscopes-qt -exec rm -rf {} +

# The licence of every bundled library that is not Qt's (Qt's ICU: licenses/ICU-73.txt), from its
# distribution package
BUNDLED=()
for lib in "$APPDIR"/usr/lib/*.so*; do
    name="$(basename "$lib")"
    case "$name" in libQt6*|libicu*) continue ;; esac
    pkg="$(dpkg -S "*/$name" 2>/dev/null | head -1 | cut -d: -f1)"
    [ -n "$pkg" ] && [ -f "/usr/share/doc/$pkg/copyright" ] ||
        { echo "ERROR: bundled $name: no distribution package or copyright file found" >&2; exit 1; }
    cp "/usr/share/doc/$pkg/copyright" "$DOC/licenses/$pkg-copyright.txt"
    BUNDLED+=("$name ($pkg $(dpkg-query -W -f='${Version}' "$pkg"))")
done
{
    echo "Bundled with the Qt libraries (licence texts next to this file, <package>-copyright.txt):"
    printf '  %s\n' "${BUNDLED[@]}"
} > "$DOC/licenses/bundled-libraries.txt"

# No CRLF text in the packages: udev would not match a rule that ends its values in CR
crlf="$(grep -rlI $'\r' "$APPDIR" || true)"
[ -z "$crlf" ] || { echo "ERROR: CRLF line endings in:" >&2; echo "$crlf" >&2; exit 1; }

# --- 4. AppImage -----------------------------------------------------------------------------
echo "[4/5] AppImage"
(cd "$WORK" && OUTPUT="$OUT/$APPIMAGE" LINUXDEPLOY_OUTPUT_VERSION="$VERSION" \
    "$TOOLS/linuxdeploy-x86_64.AppImage" --appdir "$APPDIR" "${args[@]}" --output appimage \
    > "$WORK/appimage.log" 2>&1) || { tail -30 "$WORK/appimage.log" >&2; exit 1; }
# What went into the AppImage: nothing from the exclude list, a licence for every library
(cd "$WORK" && rm -rf squashfs-root && "$OUT/$APPIMAGE" --appimage-extract > /dev/null)
for lib in "$WORK"/squashfs-root/usr/lib/*.so*; do
    name="$(basename "$lib")"
    for e in "${EXCLUDE[@]}"; do
        # shellcheck disable=SC2053  # $e is a glob
        [[ $name == $e ]] && { echo "ERROR: the AppImage bundles excluded $name" >&2; exit 1; }
    done
    case "$name" in
    libQt6*) ;;
    libicu*)
        ls "$DOC"/licenses/ICU-*.txt > /dev/null 2>&1 ||
            { echo "ERROR: the AppImage bundles $name, licenses/ has no ICU-*.txt" >&2; exit 1; } ;;
    *)
        grep -q "^  $name " "$DOC/licenses/bundled-libraries.txt" ||
            { echo "ERROR: the AppImage bundles $name without its licence" >&2; exit 1; } ;;
    esac
done
rm -rf "$WORK/squashfs-root"

# --- 5. .deb ---------------------------------------------------------------------------------
echo "[5/5] .deb"
DEBROOT="$WORK/deb"
mkdir -p "$DEBROOT/opt/xscopes-qt" "$DEBROOT/usr/bin" "$DEBROOT/DEBIAN"
cp -a "$APPDIR/usr/bin" "$APPDIR/usr/lib" "$APPDIR/usr/plugins" "$DEBROOT/opt/xscopes-qt/"
[ -d "$APPDIR/usr/translations" ] && cp -a "$APPDIR/usr/translations" "$DEBROOT/opt/xscopes-qt/"
rm -rf "$DEBROOT/opt/xscopes-qt/lib/udev"
mkdir -p "$DEBROOT/usr/share" "$DEBROOT/usr/lib"
cp -a "$APPDIR/usr/share/applications" "$APPDIR/usr/share/icons" "$APPDIR/usr/share/doc" "$DEBROOT/usr/share/"
cp -a "$APPDIR/usr/lib/udev" "$DEBROOT/usr/lib/"
cat > "$DEBROOT/usr/bin/xscope" <<'EOF'
#!/bin/sh
exec /opt/xscopes-qt/bin/xscope "$@"
EOF
chmod 755 "$DEBROOT/usr/bin/xscope"
# Debian keeps a package's licence summary as usr/share/doc/<package>/copyright
cat > "$DEBROOT/usr/share/doc/xscopes-qt/copyright" <<EOF
XScopes Interface $VERSION
Copyright (C) 2013-2026 Gabotronics
License: GPL-3.0-or-later, full text in gpl.txt in this folder.
Source: https://github.com/ganzziani/xscopes-qt/releases/tag/v$VERSION
Third-party components (Qt $QTVER, ICU, dfu-programmer, QCustomPlot, QextSerialPort, Liberation
Mono and the bundled libraries) and their licences: licenses/README.md in this folder.
EOF

# Depends: what the binaries need from the system, bundled libraries left out
shlib="$WORK/shlibdeps"
mkdir -p "$shlib/debian"
printf 'Source: xscopes-qt\n\nPackage: xscopes-qt\nArchitecture: amd64\n' > "$shlib/debian/control"
mapfile -t elfs < <(find "$DEBROOT/opt" -type f \( -name '*.so*' -o -perm -u+x \) -exec sh -c \
    'head -c4 "$1" | grep -q ELF && echo "$1"' _ {} \;)
DEPENDS="$(cd "$shlib" && dpkg-shlibdeps -O --ignore-missing-info -l"$DEBROOT/opt/xscopes-qt/lib" \
    "${elfs[@]}" 2>/dev/null | sed -n 's/^shlibs:Depends=//p')"
[ -n "$DEPENDS" ] || { echo "ERROR: dpkg-shlibdeps found no dependencies" >&2; exit 1; }

cat > "$DEBROOT/DEBIAN/control" <<EOF
Package: xscopes-qt
Version: $VERSION-1
Architecture: amd64
Maintainer: $DEB_MAINTAINER
Installed-Size: $(du -sk --exclude=DEBIAN "$DEBROOT" | cut -f1)
Depends: $DEPENDS
Section: electronics
Priority: optional
Homepage: https://www.gabotronics.com
Description: PC interface for the Gabotronics XScopes and Oscilloscope Watch
 Shows the waveforms of the Gabotronics XScopes, Xprotolab and Xminilab oscilloscopes and
 the Oscilloscope Watch, controls the instrument (oscilloscope, logic analyzer, AWG, meter,
 protocol sniffer) and updates its firmware. Qt $QTVER is bundled in /opt/xscopes-qt.
EOF
cat > "$DEBROOT/DEBIAN/postinst" <<'EOF'
#!/bin/sh
set -e
# The udev rule lets the signed-in user open the device and its bootloader
if [ "$1" = configure ] && command -v udevadm > /dev/null; then
    udevadm control --reload-rules || true
    udevadm trigger --subsystem-match=usb || true
fi
EOF
cat > "$DEBROOT/DEBIAN/postrm" <<'EOF'
#!/bin/sh
set -e
if [ "$1" = remove ] && command -v udevadm > /dev/null; then
    udevadm control --reload-rules || true
fi
EOF
chmod 755 "$DEBROOT/DEBIAN/postinst" "$DEBROOT/DEBIAN/postrm"
dpkg-deb --root-owner-group -Zxz --build "$DEBROOT" "$OUT/$DEB" > /dev/null

(cd "$OUT" && sha256sum "$APPIMAGE" "$DEB" > SHA256SUMS)
echo "Done ($COMMIT):"
ls -l "$OUT"
