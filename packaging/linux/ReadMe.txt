XScopes Interface
=================

PC software for the Gabotronics XScopes / Xprotolab oscilloscopes and the Oscilloscope Watch:
it shows the device's waveforms, controls the instrument and updates its firmware. This build
is for 64-bit Linux (x86_64) with glibc 2.34 or newer: Ubuntu 22.04, Debian 12, Fedora 36,
RHEL 9 and later.

The device manual is online:
https://www.gabotronics.com/download/xscopes/xscopes-manual.pdf

Installing
----------

Debian, Ubuntu and their derivatives: install the .deb, for example

    sudo apt install ./xscopes-qt_@VERSION@-1_amd64.deb

It puts the application in /opt/xscopes-qt, the "xscope" command and a menu entry in /usr,
and a udev rule that lets the signed-in user open the device.

Fedora, openSUSE, Arch and any other distribution: use the AppImage. Make it executable and run it:

    chmod +x XScopes-Interface-@VERSION@-x86_64.AppImage
    ./XScopes-Interface-@VERSION@-x86_64.AppImage

Once, so that the application can open the device without root, install the udev rule:

    ./XScopes-Interface-@VERSION@-x86_64.AppImage --install-udev-rules

The AppImage needs FUSE 2 (libfuse2 or libfuse2t64 on Ubuntu, fuse-libs on Fedora). Without
it, run it with --appimage-extract-and-run. The application uses the system's libusb-1.0
(libusb-1.0-0 on Debian/Ubuntu, libusb1 on Fedora; installed on nearly every desktop).

Connecting
----------

The application connects to the device when it starts. If the device was plugged in later,
press "Connect" in the Options tab. If it says it cannot open the device, the udev rule is
missing (see above): install it, then unplug the device and plug it in again.

To use a serial port instead, choose "Serial port" and the port in the Options tab. Your user
needs access to the port (the "dialout" group on most distributions).

Firmware updates
----------------

Press "UPGRADE FIRMWARE" in the Options tab; no other tool is needed. While the device is
connected, it starts its bootloader by itself. XScopes/Xprotolab units with older firmware
cannot: hold the K1 button while powering the device on instead. The update window tells you
what to do. The udev rule covers the bootloader too (USB IDs 03EB:2FE4 and 03EB:2FEC).

Uninstalling
------------

The .deb: sudo apt remove xscopes-qt. The AppImage: delete the file, and the udev rule with
sudo rm /etc/udev/rules.d/64-xscope.rules. Settings are in ~/.config/Gabotronics.

License and source code
-----------------------

Copyright (C) 2013-2026 Gabotronics. Free software under the GNU GPL v3 or later (gpl.txt),
with ABSOLUTELY NO WARRANTY. Third-party components and their licences: licenses/README.md

The complete source code of this version is published next to this package, in the release
v@VERSION@ at https://github.com/ganzziani/xscopes-qt/releases/tag/v@VERSION@ : the "Source
code" archives of that release (the application and the scripts that build this package), and
the sources of the Qt @QTVER@ libraries it ships with.
