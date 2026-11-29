# Packaging

Windows: an installer. Linux: an AppImage and a `.deb`. macOS: a DMG, built on GitHub's macOS runners.

The version is written once, as `VERSION` in [`XprotolabInterface.pro`](../XprotolabInterface.pro).
qmake puts it in the executable's version resource, the code gets it as `APP_VERSION_STRING`,
and the installer build reads it for the installer's name and version.

## Windows installer

### Prerequisites

* Qt 6.8 or newer, MSVC 2022 64-bit kit. Default `C:\Qt\6.12.0\msvc2022_64`; set `QTDIR` for
  another one.
* Visual Studio 2022 with the C++ desktop tools (found through `vswhere`).
* [NSIS 3](https://nsis.sourceforge.io/Download), on `PATH`, in `C:\Program Files (x86)\NSIS`,
  or named by `MAKENSIS`.
* Python 3 (`py.exe` or `python.exe` on `PATH`, or `PYTHON`) and the documentation of the kit's
  Qt version (`C:\Qt\Docs\Qt-<version>`, added with the Qt Maintenance Tool; `QTDOCS` for
  another place). `qt-third-party.py` writes the payload's `licenses\Qt-third-party.txt` from
  it: the notices of the third-party code inside the Qt DLLs, always for the Qt that ships.

### Build

```
packaging\windows\build-installer.bat
```

It builds the release executable out of tree, stages it with `windeployqt`, checks the files
and packs `XScopes-Interface-<version>-win64-setup.exe` into `windows\dist\` next to the script
(git-ignored). The build dir, which stays out of the
repository, defaults to `%TEMP%\xscopes-qt-build\win64-release` (`XSCOPE_BUILD_DIR` changes
it); it is reused between runs, so a rebuild is incremental. `\clean` deletes it.

Run with no options (a double click in Explorer does that) it builds the **per-user** installer,
keeps its window open at the end so the result or the error can be read, and allows a dirty
working tree - a test build. Any explicit invocation checks first that the tree is committed,
because the source GitHub publishes for the release tag has to be the source of the binary.
`/dirty` skips that check. The installer that ships to users is the all-users one: **pass
`/machine` for a release.**

No source archive is built: GitHub attaches "Source code (zip)" and "(tar.gz)" to the release
tag itself, and `packaging/` is tracked, so that archive is the complete source the GPL asks for
(see [licenses/README.md](../licenses/README.md)).

| Option | Meaning |
|---|---|
| `/user` | current user only, into `%LOCALAPPDATA%\Programs`, no admin rights (default) |
| `/machine` | all users, into Program Files, needs admin rights; the release build |
| `/nobuild` | reuse the executable already built, only re-pack |
| `/clean` | delete the build dir first |
| `/out <dir>` | write the installer there (default `windows\dist`) |

The staged `<build dir>\stage\core` folder is a complete portable build: zip it and it runs
wherever it is unpacked. The final summary names the scope of the installer it wrote, and warns
when that is not the `/machine` one.

### What it installs

* `xscope.exe`, the Qt runtime (no translations, no OpenGL/DirectX compilers), `libusb-1.0.dll`
  (a separate DLL, so it stays replaceable under the LGPL) and the Visual C++ runtime next to
  the executable, so no `vcredist` is needed.
* `ReadMe.txt` (the user's notes, [windows/ReadMe.txt](windows/ReadMe.txt)), `gpl.txt`,
  `licenses\` and the generated `licenses\Qt-third-party.txt`. See
  [licenses/README.md](../licenses/README.md); none of them is optional.
* Optional Start menu entries (the app, the online manual as a `.url`, the uninstaller), ticked
  by default, and a desktop shortcut, which is **unticked** by default (`Section /o` in
  `installer.nsi`). The manual itself is not shipped; `MANUAL_URL` points to the PDF on
  gabotronics.com.
* No USB driver. The firmware's MS OS descriptors make Windows bind WinUSB by itself; older
  firmware needs Zadig. Atmel's `libusb0` DFU driver is not shipped: libusb 1.0 cannot use it.

It closes a running copy first, removes an older version from the same folder, keeps the
folder chosen last time, and writes the "Installed apps" entry and the `App Paths` key. The
uninstaller removes all of it and asks whether to delete the settings too.

NSIS was chosen over the Qt Installer Framework, which was tried on 2026-11-19: the QIF
installer was 3.6 times larger and every installation carries a 37 MB maintenance tool. QIF
is only worth it if all three platforms should share one installer framework.

### Code signing

Nothing is signed yet. Unsigned, the installer gets SmartScreen's "unrecognised app" warning,
and Windows Defender has flagged the NSIS uninstaller as `Trojan:Win32/Bearfoos.A!ml` (a
false positive, seen on 2026-11-19, withdrawn by Microsoft by 2026-11-22).

The build signs everything when a certificate is set: `SIGNCERT` (subject name) or `SIGNTHUMB`
(SHA-1 thumbprint), optionally `TIMESTAMP_URL` (default `http://timestamp.digicert.com`).

```
set SIGNCERT=Gabotronics S.A.
packaging\windows\build-installer.bat
```

The script signs `xscope.exe` with `signtool`, then NSIS signs the installer (`!finalize`) and
the uninstaller embedded in it (`!uninstfinalize`), through a generated, git-ignored
`windows\signing.nsh`.

Certificate options (checked 2026-11):

| Option | Cost | Notes |
|---|---|---|
| [SignPath Foundation](https://signpath.org) | free for open source | Signs as "SignPath Foundation", not Gabotronics. Needs the release built on GitHub Actions and approved per release. Signs only the finished installer, so the uninstaller stays unsigned. |
| Azure Artifact Signing | about $10/month | Organizations in the USA, Canada, EU and UK; individuals in the USA and Canada only. |
| OV certificate (DigiCert, Sectigo, ...) | $150-300/year | The key must be on a hardware token or a cloud HSM. |

Signing does not give SmartScreen reputation at once; it builds up with downloads under the
same publisher name, so keep that name stable.

To check a release for the Defender false positive, install it (a `/user` build needs no admin
rights) and scan the uninstaller:
`"%ProgramFiles%\Windows Defender\MpCmdRun.exe" -Scan -ScanType 3 -File <install dir>\uninstall.exe -DisableRemediation`
(exit code 2 means a detection). The uninstaller depends only on the script, the name and
version and the NSIS version, so one check covers a release. Report a detection at
<https://www.microsoft.com/en-us/wdsi/filesubmission>.

### Not done

* A certificate, see above.
* Binding WinUSB from the installer (libwdi), for PCs where Atmel's `libusb0` driver is
  already bound to the bootloader.
* ARM64 and 32-bit builds.

## macOS package

[`macos/build-macos.sh`](macos/build-macos.sh) builds `XScopes-Interface-<version>-macos.dmg`: one
universal app, "XScopes Interface.app" (Apple Silicon and Intel), for the macOS versions the Qt kit
supports (Qt 6.12: macOS 14.4 and later; the script reads it from the kit). It builds libusb from
the same verified release source as the Windows DLL (twice, joined with `lipo`), the application
with `QMAKE_APPLE_DEVICE_ARCHS="x86_64 arm64"`, adds the licences to `Contents/Resources`,
deploys Qt with `macdeployqt`, checks that every binary has both architectures and loads nothing
from outside the bundle but the system, and wraps the app, an Applications link and the ReadMe
([`macos/ReadMe.txt`](macos/ReadMe.txt)) in a DMG.

There is no Mac here: [`.github/workflows/macos.yml`](../.github/workflows/macos.yml) runs the
script on GitHub's macOS runners for every push to `master` (and `macos-ci`), every pull request
and every `v*` tag, starts the app from the DMG as a smoke test, and keeps the DMG, its SHA-256,
the logs and a screenshot as the run's artifact. Attach the tag's DMG to the release by hand.

### Signing and notarization

Without a certificate the app is signed ad hoc: it runs, but macOS blocks it once downloaded
until the user allows it in System Settings > Privacy & Security. For a release, with the Apple
Developer Program, add these repository secrets (Settings > Secrets and variables > Actions):

* `MACOS_CERTIFICATE_P12`: the "Developer ID Application" certificate with its private key,
  exported from Keychain Access as `.p12`, in base64 (`base64 -i cert.p12 | pbcopy`).
* `MACOS_CERTIFICATE_PASSWORD`: the `.p12`'s password.
* `MACOS_SIGN_IDENTITY`: the certificate's name, `Developer ID Application: <name> (<team ID>)`.
* `NOTARY_APPLE_ID`, `NOTARY_TEAM_ID`, `NOTARY_PASSWORD` (an app-specific password of that Apple
  ID, from account.apple.com): the DMG is then notarized and the ticket stapled to it.

The same script runs on a Mac with Xcode and Qt (`QTDIR`, `QT_DOCS`, `MACOS_SIGN_IDENTITY`, ...;
see its header), with `--dirty` for test builds.

### Not done

* A test on a real Mac with the scope: USB, the firmware upgrade, serial ports, `mac-css.qss`.
* A new `gt.icns` (Bitmaps): it is still the 2014 design.

## Linux packages

[`linux/build-linux.sh`](linux/build-linux.sh) builds both from one AppDir:

* `XScopes-Interface-<version>-x86_64.AppImage`: one file for any distribution. Started with
  `--install-udev-rules` it installs the udev rule (sudo), so the device and its bootloader open
  without root ([`linux/AppRun`](linux/AppRun)).
* `xscopes-qt_<version>-1_amd64.deb`: Debian, Ubuntu and derivatives. The application and its
  libraries go to `/opt/xscopes-qt`, with `/usr/bin/xscope`, the menu entry, the icons, the udev
  rule (`/usr/lib/udev/rules.d/64-xscope.rules`, reloaded by `postinst`) and the licences in
  `/usr/share/doc/xscopes-qt`. Its `Depends` come from `dpkg-shlibdeps`. It has the old
  2016 package's name, so it replaces that one.

Both bundle Qt (distributions ship Qt older than the 6.8 the application needs), Qt's ICU 73 and
the X11 helper libraries that Qt's xcb plugin needs and some desktops lack (xcb-util family,
`libxkbcommon-x11`). Everything a desktop has anyway comes from the system: glibc, GLib, D-Bus,
systemd/udev, libxcb, fonts, OpenGL, and libusb (never bundled: it has to match the kernel and
udev). The Qt plugin of linuxdeploy ignores linuxdeploy's exclude list, so the script removes
those libraries again and then checks the AppImage: nothing excluded, a licence for every library.

### Build (release)

On the oldest distribution the packages must run on: the [`linux/Dockerfile`](linux/Dockerfile)
container is Ubuntu 22.04 (glibc 2.34+: Ubuntu 22.04, Debian 12, RHEL 9 and later). A build on
Ubuntu 24.04 needs glibc 2.38. The container has Qt 6.12.0 (aqtinstall), linuxdeploy and its Qt
plugin; the repository is mounted read only, the Qt documentation (for `Qt-third-party.txt`) too.

* Windows, with Docker Desktop running: `packaging\linux\build-linux-docker.bat`
  (`QTDOCS` = Qt documentation root, default `C:\Qt\Docs`; packages in `packaging\linux\dist`).
* Linux or macOS with Docker: `packaging/linux/build-in-docker.sh` (`QT_DOCS_HOST`, `OUT_HOST`).
* Without Docker, on a Linux box: `packaging/linux/build-linux.sh` with `QTDIR`, `QT_DOCS` and
  `LINUXDEPLOY_DIR` (see the script's header).

Like `build-installer.bat`, it builds `HEAD` of a clean tree (`git archive`) and refuses a dirty
one; `--dirty` builds the working tree's tracked files, for tests. The packages, with
`SHA256SUMS`, go to the output folder.

### Test

Under WSL (WSLg shows the window): `sudo apt install ./xscopes-qt_<version>-1_amd64.deb` and run
`xscope`; the AppImage runs with `--appimage-extract-and-run` where FUSE 2 is missing. A device
needs usbipd-win to reach WSL, and then leaves Windows.

### Not done

* A device on a real Linux box: the udev rule, the bootloader, a serial port.
* Signing (AppImage signatures, a signed apt repository).
* Wayland: the bundle has only the xcb platform plugin, which runs on XWayland.
