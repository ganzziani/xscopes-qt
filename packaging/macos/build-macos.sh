#!/bin/bash
# Builds the macOS package of the XScopes Interface: XScopes-Interface-<version>-macos.dmg, one
# universal app (Apple Silicon and Intel) for the macOS versions the Qt kit supports (Qt 6.12:
# macOS 14.4 and later).
#
#   packaging/macos/build-macos.sh [--dirty]
#
# Runs on a Mac with Xcode; .github/workflows/macos.yml runs it on GitHub's macOS runners. Without
# --dirty the tree must be clean and the app is built from HEAD (git archive); --dirty takes the
# working tree's tracked files as they are, for tests. macOS ships bash 3.2: keep it compatible.
#
# Environment (defaults in brackets):
#   QTDIR                Qt kit                                           [~/Qt/6.12.0/macos]
#   QT_DOCS              Qt documentation root, for the Qt notices         [<QTDIR>/../../Docs]
#   WORK                 build folder, wiped first                        [~/build/xscopes-macos]
#   OUT                  where the DMG goes                               [<WORK>/dist]
#   MACOS_SIGN_IDENTITY  a "Developer ID Application: ..." identity in the keychain. Without it
#                        the app is signed ad hoc: it runs, but Gatekeeper blocks it once downloaded.
#   NOTARY_APPLE_ID, NOTARY_TEAM_ID, NOTARY_PASSWORD (an app-specific password): with an identity,
#                        the DMG is notarized by Apple and the ticket stapled to it.
set -euo pipefail

# --- failures ----------------------------------------------------------------------------------
# A failure is printed, and in GitHub Actions also written as an error annotation, which anyone can
# read without signing in (a public repository's job logs need a GitHub account).
STEP="setup"
REPORTED=0
report() {      # report < text
    local text
    text="$(cat)"
    printf '%s\n' "$text" >&2
    if [ -n "${GITHUB_ACTIONS:-}" ]; then
        text="${text//%/%25}"
        text="${text//$'\r'/}"
        text="${text//$'\n'/%0A}"
        echo "::error title=build-macos.sh, $STEP::$text"
    fi
    REPORTED=1
}
# (here-strings, not pipes: report has to run in this shell, where REPORTED is read)
die() { report <<< "$(printf '%s\n' "$@")"; exit 1; }
die_log() {     # die_log <message> <log file>...: the message and the end of each log
    local msg="$1" text f
    shift
    text="$(echo "$msg"; for f in "$@"; do if [ -f "$f" ]; then echo "--- ${f##*/}"; tail -40 "$f"; fi; done)"
    report <<< "$text"
    exit 1
}
trap 'FAILED_CMD="$BASH_COMMAND"; FAILED_LINE=$LINENO' ERR
trap 'rc=$?; if [ $rc -ne 0 ] && [ $REPORTED = 0 ]; then
          report <<< "exit $rc at line ${FAILED_LINE:-?}: ${FAILED_CMD:-?}"; fi' EXIT

DIRTY=0
case "${1:-}" in
    --dirty) DIRTY=1 ;;
    "") ;;
    *) echo "usage: $0 [--dirty]" >&2; exit 2 ;;
esac

HERE="$(cd "$(dirname "$0")" && pwd)"
REPO="$(cd "$HERE/../.." && pwd)"
QTDIR="${QTDIR:-$HOME/Qt/6.12.0/macos}"
QT_DOCS="${QT_DOCS:-$(dirname "$(dirname "$QTDIR")")/Docs}"
WORK="${WORK:-$HOME/build/xscopes-macos}"
OUT="${OUT:-$WORK/dist}"
SIGN_ID="${MACOS_SIGN_IDENTITY:-}"
JOBS="$(sysctl -n hw.ncpu)"

# libusb: the release source the Windows DLL comes from too (licenses/README.md)
LIBUSB_VERSION=1.0.30
LIBUSB_SHA256=fea36f34f9156400209595e300840767ab1a385ede1dc7ee893015aea9c6dbaf
LIBUSB_URL="https://github.com/libusb/libusb/releases/download/v$LIBUSB_VERSION/libusb-$LIBUSB_VERSION.tar.bz2"

[ -x "$QTDIR/bin/qmake" ] || die "no qmake in $QTDIR/bin (set QTDIR to the Qt kit)"
VERSION="$(sed -n 's/^VERSION *= *//p' "$REPO/XprotolabInterface.pro" | tr -d '\r')"
QTVER="$("$QTDIR/bin/qmake" -query QT_VERSION)"
# The oldest macOS the Qt kit runs on; libusb is built for the same one
MACOS_MIN="$(sed -n 's/^QMAKE_MACOSX_DEPLOYMENT_TARGET *= *//p' "$QTDIR/mkspecs/qconfig.pri" | tr -d '\r')"
[ -n "$MACOS_MIN" ] || die "no QMAKE_MACOSX_DEPLOYMENT_TARGET in $QTDIR/mkspecs/qconfig.pri"
APPNAME="XScopes Interface"
DMG="XScopes-Interface-$VERSION-macos.dmg"
# The repository's text as stored (LF), whatever the checkout converts
GIT=(git -C "$REPO" -c "safe.directory=*" --no-optional-locks)

echo "XScopes Interface $VERSION, Qt $QTVER, macOS $MACOS_MIN and later, $(sw_vers -productName) $(sw_vers -productVersion)"
[ -d "$QT_DOCS/Qt-$QTVER/qtcore" ] ||
    die "no Qt $QTVER documentation under $QT_DOCS (its attribution pages give the Qt notices)"

# --- 1. source -------------------------------------------------------------------------------
STEP="1/6 source"
if [ $DIRTY = 0 ] && [ -n "$("${GIT[@]}" status --porcelain)" ]; then
    die "the working tree has changes; commit them, or pass --dirty for a test build" \
        "$("${GIT[@]}" status --short)"
fi
COMMIT="$("${GIT[@]}" rev-parse --short HEAD)"
[ $DIRTY = 1 ] && COMMIT="$COMMIT+dirty"
echo "[1/6] Source: $COMMIT"
rm -rf "$WORK"
mkdir -p "$WORK/src" "$WORK/build" "$OUT"
if [ $DIRTY = 1 ]; then
    (cd "$REPO" && "${GIT[@]}" ls-files -z | tar --null -T - -cf -) | tar -x -C "$WORK/src"
else
    "${GIT[@]}" -c core.autocrlf=false archive HEAD | tar -x -C "$WORK/src"
fi

# --- 2. libusb, universal --------------------------------------------------------------------
STEP="2/6 libusb"
echo "[2/6] libusb $LIBUSB_VERSION"
curl -sSfL -o "$WORK/libusb.tar.bz2" "$LIBUSB_URL" || die "could not download $LIBUSB_URL"
echo "$LIBUSB_SHA256  $WORK/libusb.tar.bz2" | shasum -a 256 -c - > /dev/null ||
    die "libusb-$LIBUSB_VERSION.tar.bz2 does not match its SHA-256"
build_libusb() {    # build_libusb <arch> <autoconf host>
    local src="$WORK/libusb-src-$1"
    mkdir -p "$src"
    tar -xjf "$WORK/libusb.tar.bz2" -C "$src" --strip-components 1
    (cd "$src" &&
        ./configure --host="$2" --prefix="$WORK/libusb-$1" --disable-static \
            CC="clang -arch $1" CFLAGS="-O2 -mmacosx-version-min=$MACOS_MIN" \
            LDFLAGS="-mmacosx-version-min=$MACOS_MIN" > configure.log 2>&1 &&
        make -j"$JOBS" > make.log 2>&1 && make install > install.log 2>&1) ||
        die_log "libusb did not build for $1" "$src/configure.log" "$src/make.log" "$src/install.log"
}
build_libusb arm64 aarch64-apple-darwin
build_libusb x86_64 x86_64-apple-darwin
LIBUSB="$WORK/libusb/lib/libusb-1.0.0.dylib"
mkdir -p "$WORK/libusb/lib"
lipo -create "$WORK/libusb-arm64/lib/libusb-1.0.0.dylib" "$WORK/libusb-x86_64/lib/libusb-1.0.0.dylib" \
    -output "$LIBUSB"
install_name_tool -id "$LIBUSB" "$LIBUSB"     # macdeployqt moves it into the bundle and renames it

# --- 3. build --------------------------------------------------------------------------------
STEP="3/6 build"
echo "[3/6] Building"
(cd "$WORK/build" &&
    "$QTDIR/bin/qmake" "$WORK/src/XprotolabInterface.pro" CONFIG+=release \
        "QMAKE_APPLE_DEVICE_ARCHS=x86_64 arm64" "LIBUSB_MAC=$LIBUSB" > qmake.log 2>&1) ||
    die_log "qmake failed" "$WORK/build/qmake.log"
(cd "$WORK/build" && make -j"$JOBS" > make.log 2>&1) ||
    die "the build failed:" "$(grep -E ' error:|Error [0-9]' "$WORK/build/make.log" | head -40)"
grep -E ' warning:' "$WORK/build/make.log" | grep -v -E 'qcustomplot|extserialport|third_party|/Qt/' | sort -u | head -20 || true

# --- 4. bundle -------------------------------------------------------------------------------
STEP="4/6 bundle"
echo "[4/6] App bundle"
APP="$WORK/$APPNAME.app"
[ -d "$WORK/build/xscope.app" ] || die "the build made no xscope.app"
mv "$WORK/build/xscope.app" "$APP"
RES="$APP/Contents/Resources"
# The licences (licenses/README.md, packaging checklist), as next to the Windows xscope.exe
cp "$WORK/src/gpl.txt" "$RES/"
mkdir -p "$RES/licenses/dfu-programmer"
cp "$WORK/src/licenses/"* "$RES/licenses/"
# ICU's licence only if Qt brings its own ICU (the Linux kit does); with macOS's libicucore it is the system's
if ! otool -L "$QTDIR/lib/QtCore.framework/Versions/A/QtCore" | tail -n +2 | grep -v '/usr/lib/' | grep -q -i icu; then
    rm -f "$RES/licenses/ICU-73.txt"
fi
for f in COPYING AUTHORS PATCHES.md; do cp "$WORK/src/third_party/dfu-programmer/$f" "$RES/licenses/dfu-programmer/"; done
python3 -I "$WORK/src/packaging/windows/qt-third-party.py" --platform macos \
    --version "$QTVER" --docs "$QT_DOCS" --out "$RES/licenses/Qt-third-party.txt"
sed -e "s/@VERSION@/$VERSION/g" -e "s/@QTVER@/$QTVER/g" -e "s/@MACOS_MIN@/$MACOS_MIN/g" \
    "$WORK/src/packaging/macos/ReadMe.txt" > "$RES/ReadMe.txt"

# Qt's frameworks and plugins and libusb into the bundle, then the signature over all of it
if [ -n "$SIGN_ID" ]; then
    "$QTDIR/bin/macdeployqt" "$APP" -always-overwrite "-sign-for-notarization=$SIGN_ID" > "$WORK/macdeployqt.log" 2>&1 ||
        die_log "macdeployqt failed" "$WORK/macdeployqt.log"
else
    "$QTDIR/bin/macdeployqt" "$APP" -always-overwrite > "$WORK/macdeployqt.log" 2>&1 ||
        die_log "macdeployqt failed" "$WORK/macdeployqt.log"
    codesign --force --deep --sign - "$APP"
fi

# --- 5. checks -------------------------------------------------------------------------------
STEP="5/6 checks"
echo "[5/6] Checks"
BIN="$APP/Contents/MacOS/xscope"
BUNDLED_USB="$APP/Contents/Frameworks/libusb-1.0.0.dylib"
[ -f "$BUNDLED_USB" ] || die_log "macdeployqt did not bundle libusb" "$WORK/macdeployqt.log"
for f in "$BIN" "$BUNDLED_USB" "$APP/Contents/Frameworks/QtCore.framework/Versions/A/QtCore"; do
    archs="$(lipo -archs "$f")"
    case " $archs " in *" arm64 "*) ;; *) die "$f has no arm64 ($archs)" ;; esac
    case " $archs " in *" x86_64 "*) ;; *) die "$f has no x86_64 ($archs)" ;; esac
done
# Nothing may load from outside the bundle but the system: no Qt kit, no build folder, no Homebrew
# (otool -L prints a "<file> (architecture ...):" header per architecture of a universal file)
stray="$(for f in "$BIN" "$BUNDLED_USB"; do otool -L "$f"; done | grep -v ':$' |
    grep -v -E '@executable_path|@rpath|@loader_path|/usr/lib/|/System/Library/' || true)"
[ -z "$stray" ] || die "links outside the bundle:" "$stray"
codesign --verify --deep --strict "$APP" 2>&1 || die "the app's signature does not verify"
echo "  $(lipo -archs "$BIN"), minimum macOS $(otool -l "$BIN" | awk '/minos/ {print $2; exit}'), signed $( [ -n "$SIGN_ID" ] && echo "by $SIGN_ID" || echo "ad hoc")"

# --- 6. DMG ----------------------------------------------------------------------------------
STEP="6/6 DMG"
echo "[6/6] DMG"
STAGE="$WORK/dmg"
mkdir -p "$STAGE"
ditto "$APP" "$STAGE/$APPNAME.app"
ln -s /Applications "$STAGE/Applications"
cp "$RES/ReadMe.txt" "$STAGE/ReadMe.txt"
# hdiutil fails now and then on CI machines ("Resource busy"): try again
for try in 1 2 3; do
    hdiutil create -volname "$APPNAME $VERSION" -srcfolder "$STAGE" -ov -format UDZO "$OUT/$DMG" > /dev/null && break
    [ $try = 3 ] && die "hdiutil create failed"
    sleep 5
done
if [ -n "$SIGN_ID" ]; then
    codesign --sign "$SIGN_ID" --timestamp "$OUT/$DMG"
    if [ -n "${NOTARY_APPLE_ID:-}" ] && [ -n "${NOTARY_TEAM_ID:-}" ] && [ -n "${NOTARY_PASSWORD:-}" ]; then
        echo "  notarizing (Apple's service, usually a few minutes)"
        result="$(xcrun notarytool submit "$OUT/$DMG" --apple-id "$NOTARY_APPLE_ID" --team-id "$NOTARY_TEAM_ID" \
            --password "$NOTARY_PASSWORD" --wait 2>&1)" || true
        echo "$result" | sed 's/^/    /'
        echo "$result" | grep -q 'status: Accepted' || die "notarization was not accepted" "$result"
        xcrun stapler staple "$OUT/$DMG"
    else
        echo "  not notarized (NOTARY_APPLE_ID, NOTARY_TEAM_ID, NOTARY_PASSWORD not set)"
    fi
fi
(cd "$OUT" && shasum -a 256 "$DMG" > "$DMG.sha256")
echo "Done ($COMMIT):"
ls -l "$OUT"
