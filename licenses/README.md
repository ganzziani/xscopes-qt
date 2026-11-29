# Licences and third-party notices

The XScopes Interface is distributed under the GNU GPL v3 or later: the full text is
[`gpl.txt`](../gpl.txt) in the repository root, and it must ship next to the application binary.

It contains third-party code under other licences. Nothing here is optional: keep this folder,
`gpl.txt` and `third_party/dfu-programmer/COPYING` with any binary distribution.

| Component | Version | Licence | Licence text | Source |
|---|---|---|---|---|
| XScopes Interface (this application) | — | GPL-3.0-or-later | [`gpl.txt`](../gpl.txt) | this repository |
| [Qt](https://www.qt.io/) 6 | 6.12.0, shipped as `Qt6*.dll` + plugins (Linux: `libQt6*.so.6` + plugins) | LGPL-3.0, GPL-2.0 or GPL-3.0 (used here under GPL-3.0) | [`gpl.txt`](../gpl.txt) | <https://download.qt.io/archive/qt/6.12/6.12.0/submodules/> (`qtbase`, `qtsvg`, `qtserialport`) |
| Third-party code inside the Qt libraries (PCRE2, zlib, libpng, libjpeg-turbo, FreeType, HarfBuzz, …) | as bundled in Qt 6.12.0 | BSD, MIT, Zlib, IJG, FTL and others, per component | `Qt-third-party.txt`, written into each binary distribution (see below) | part of the Qt sources above |
| [dfu-programmer](https://github.com/dfu-programmer/dfu-programmer) | 1.1.0, linked into the binary | GPL-2.0-or-later (distributed here under GPL-3.0) | [`third_party/dfu-programmer/COPYING`](../third_party/dfu-programmer/COPYING) | [`third_party/dfu-programmer/`](../third_party/dfu-programmer/) — upstream tag `v1.1.0`, changes in `PATCHES.md` and noted at the top of each changed file; credits in `AUTHORS` |
| [QCustomPlot](https://www.qcustomplot.com/) | 2.1.1 | GPL-3.0-or-later | [`gpl.txt`](../gpl.txt); notice in [`qcustomplot.h`](../qcustomplot.h) | [`qcustomplot.cpp`](../qcustomplot.cpp), [`qcustomplot.h`](../qcustomplot.h) — `savePdf()` commented out, noted at the top of `qcustomplot.cpp` |
| [QextSerialPort](https://github.com/qextserialport/qextserialport) | vendored | MIT | [`MIT-QextSerialPort.txt`](MIT-QextSerialPort.txt) (also in every file header) | [`extserialport/`](../extserialport/) — patched for Qt 6 only |
| [ICU](https://icu.unicode.org/) (Linux packages only) | 73.2, shipped as `libicu*.so.73` with Qt's Linux libraries | Unicode/ICU licence (permissive) and the notices of its parts | [`ICU-73.txt`](ICU-73.txt) | <https://github.com/unicode-org/icu/releases/tag/release-73-2>, unmodified |
| X11 helper libraries (Linux packages only): `libxcb-cursor`, `-icccm`, `-image`, `-keysyms`, `-render-util`, `-util`, `libxkbcommon-x11` | as in the build host's distribution (Ubuntu 22.04 for releases) | MIT / X11 | `<package>-copyright.txt`, copied from the distribution package by the Linux build; `bundled-libraries.txt` lists them | the distribution's source packages, unmodified |
| [libusb](https://libusb.info/) (Windows and macOS; Linux uses the system's) | 1.0.30, shipped as `libusb-1.0.dll` (macOS: `libusb-1.0.0.dylib`, built from the release source) | LGPL-2.1-or-later | [`LGPL-2.1.txt`](LGPL-2.1.txt) | <https://github.com/libusb/libusb/releases/tag/v1.0.30> (archive verified in [`libs/win/README.md`](../libs/win/README.md)) |
| [Liberation Mono](https://github.com/liberationfonts/liberation-fonts) | 2.1.5, embedded in the binary | SIL OFL 1.1 | [`OFL-1.1.txt`](OFL-1.1.txt) | [`Bitmaps/LiberationMono-Regular.ttf`](../Bitmaps/LiberationMono-Regular.ttf), [`-Bold.ttf`](../Bitmaps/LiberationMono-Bold.ttf) — unmodified |
| Visual C++ runtime (`vcruntime140*.dll`, `msvcp140*.dll`, …) | from Visual Studio 2022 | Microsoft's redistribution terms for Visual Studio | — | not open source; redistributable as part of an application |

## What this means in practice

* **GPLv3 (application, QCustomPlot)**: a binary distribution must come with the GPLv3 text
  and the complete corresponding source. Under the GPLv3 that is more than this repository:
  it includes the shared libraries the application needs, so the Qt and libusb sources too.
* **Source with each release**: publish, next to every binary download (the GitHub release
  `v<version>`), this repository at the commit the binary was built from, including the
  installer build scripts in `packaging/`, which the GPL counts as part of the source ("scripts
  used to control compilation and installation"). Nothing has to be zipped for that: GitHub
  attaches "Source code (zip)" and "Source code (tar.gz)" to every release tag by itself, and
  `packaging/` is tracked, so the archive is complete. It must be built from a clean, pushed
  commit - `build-installer.bat` refuses a dirty tree unless `/dirty` says it is a test build.
  The library sources go with it differently, because their licences differ:
  * **Qt** (used under the GPLv3): the release notes link the source archives
    `qtbase-everywhere-src-6.12.0.tar.xz`, `qtsvg-everywhere-src-6.12.0.tar.xz` and
    `qtserialport-everywhere-src-6.12.0.tar.xz` in Qt's archive
    (<https://download.qt.io/archive/qt/6.12/6.12.0/submodules/>; not `official_releases`, which
    Qt prunes). GPLv3 section 6(d) allows the source on a third party's server with clear
    directions next to the binary, but we stay responsible for it being there as long as the
    binary is offered: if Qt's archive ever drops it, attach the archives to the release.
  * **libusb** (LGPL-2.1, in the Windows and macOS packages): `libusb-1.0.30.tar.bz2` (and its `.asc` signature) is
    attached to the release. The LGPL-2.1 has no third-party server clause: the source has to
    come with the binary or "from the same place".
  The installed `ReadMe.txt` names the release, where these are.
* **Modified third-party files** must say so, with a date (GPLv3 section 5a, GPLv2 section 2a):
  the changed dfu-programmer files and `qcustomplot.cpp` carry such a note at the top. Add one
  to any third-party file changed later.
* **GPL-2.0-or-later (dfu-programmer)**: its files are compiled into the application, so the
  combined binary is distributed under GPLv3 (permitted by the "or later" clause). Keep the
  copyright headers in the vendored files and ship `COPYING`. Credits: `AUTHORS`.
* **LGPL-2.1-or-later (libusb)**: it is used as a shared library (`libusb-1.0.dll`), never
  statically linked, so a user can replace it with a modified libusb. Ship the licence text and
  this notice, and the libusb source as above. Do **not** link libusb statically.
* **Qt 6**: the modules used (Core, Gui, Widgets, Network, Svg, Serial Port) are available under
  the LGPLv3, the GPLv2 or the GPLv3. This application is GPLv3 anyway (QCustomPlot), so Qt is
  used under the GPLv3 and `gpl.txt` covers it. The DLLs ship unmodified, as `windeployqt`
  copies them.
* **Code bundled inside Qt**: Qt's DLLs contain third-party libraries whose licences (BSD, MIT,
  Zlib, IJG, FTL, …) require their copyright notices, and for some a credit, in the
  documentation of a binary distribution. `Qt-third-party.txt` carries them. It is not kept in
  the repository (the source does not contain Qt): the Windows installer build writes it into
  the payload's `licenses\` from the attribution pages in the documentation of the Qt version it builds with (`C:\Qt\Docs\Qt-<version>`,
  modules `qtcore`, `qtgui`, `qtnetwork`), leaving out components that Qt uses only on other
  platforms or to build itself. So it always matches the Qt DLLs it ships with.
* **Legal notices in the program**: the About tab shows the copyright, the GPL, the absence of
  warranty and where the source and the third-party licences are (`setupAboutTab()`).
* **MIT (QextSerialPort)**: the copyright and permission notice must accompany copies; the file
  headers do that, and `MIT-QextSerialPort.txt` exists for binary-only distributions.
* **SIL OFL 1.1 (Liberation Mono)**: the font may be bundled and modified, but it must ship with
  this licence, the copyright notice and the reserved font names, and it may not be sold on its
  own. It replaced Courier New, which was embedded until 2026-11-11 and whose EULA does not
  allow redistribution inside an application.

## Packaging checklist

Every binary distribution must carry these files. The Windows installer stages them from the
paths on the left and installs them as the paths on the right:

| In the repository | Next to the installed `xscope.exe` |
|---|---|
| `gpl.txt` | `gpl.txt` |
| `licenses/README.md` | `licenses/README.md` |
| generated by the installer build (see above) | `licenses/Qt-third-party.txt` |
| `licenses/LGPL-2.1.txt` | `licenses/LGPL-2.1.txt` |
| `licenses/MIT-QextSerialPort.txt` | `licenses/MIT-QextSerialPort.txt` |
| `licenses/OFL-1.1.txt` | `licenses/OFL-1.1.txt` |
| `third_party/dfu-programmer/COPYING` | `licenses/dfu-programmer/COPYING` |
| `third_party/dfu-programmer/AUTHORS` | `licenses/dfu-programmer/AUTHORS` |
| `third_party/dfu-programmer/PATCHES.md` | `licenses/dfu-programmer/PATCHES.md` |

The relative links in this file assume that layout (`../gpl.txt`), so keep `licenses/` and
`gpl.txt` side by side.

The Linux packages (`packaging/linux/build-linux.sh`) carry the same files in
`usr/share/doc/xscopes-qt/` (the AppImage) or `/usr/share/doc/xscopes-qt/` (the `.deb`), with
`Qt-third-party.txt` written for Linux (`qt-third-party.py --platform linux`), plus `ICU-73.txt`,
`bundled-libraries.txt` and a `<package>-copyright.txt` for every bundled library that is not
Qt's. The build stops if the AppImage holds a library without one. libusb is not shipped there.
The release notes link the Qt sources for the Linux packages as for the Windows installer.

The macOS DMG (`packaging/macos/build-macos.sh`) carries them in the app bundle's
`Contents/Resources/` (`gpl.txt` and `licenses/`, with `Qt-third-party.txt` written for macOS,
`qt-third-party.py --platform macos`). It bundles libusb as `Contents/Frameworks/libusb-1.0.0.dylib`,
built from the same `libusb-1.0.30.tar.bz2` that is attached to the release, still a separate,
replaceable library; `ICU-73.txt` goes in only if the Qt kit brings its own ICU (Qt for macOS uses
the system's).

The installed `libusb-1.0.dll` must stay a drop-in replaceable DLL (do not merge it into the
executable); the Qt DLLs and plugin folders next to it are deployed unmodified by `windeployqt`.

And with every release, outside the installer: the source archives of the tag that GitHub writes
by itself ("Source code (zip)" / "(tar.gz)"), the libusb archive attached and the Qt archives
linked as "Source with each release" above says, in a GitHub release named `v<version>`, which
is where `ReadMe.txt` sends users.
