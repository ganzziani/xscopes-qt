XScopes Interface
=================

PC software for the Gabotronics XScopes / Xprotolab oscilloscopes and the Oscilloscope Watch:
it shows the device's waveforms, controls the instrument and updates its firmware. This build
runs on macOS @MACOS_MIN@ or newer, on Apple Silicon and Intel Macs.

The device manual is online:
https://www.gabotronics.com/download/xscopes/xscopes-manual.pdf

Installing
----------

Open the .dmg and drag "XScopes Interface" onto Applications. Eject the disk image, then start
the application from Applications or Launchpad.

If macOS says it cannot check the application for malicious software, this copy is not
notarized by Apple. Open System Settings > Privacy & Security, scroll to the message about
"XScopes Interface" and press "Open Anyway".

Connecting
----------

The application connects to the device when it starts. If the device was plugged in later,
press "Connect" in the Options tab. No driver has to be installed.

To use a serial port instead, choose "Serial port" and the port in the Options tab (the
"cu." devices, for example cu.usbserial-...).

Firmware updates
----------------

Press "UPGRADE FIRMWARE" in the Options tab; no other tool is needed. While the device is
connected, it starts its bootloader by itself. XScopes/Xprotolab units with older firmware
cannot: hold the K1 button while powering the device on instead. The update window tells you
what to do.

Uninstalling
------------

Drag "XScopes Interface" from Applications to the Trash. Settings are in
~/Library/Preferences/com.gabotronics.XScopes Interface.plist.

License and source code
-----------------------

Copyright (C) 2013-2026 Gabotronics. Free software under the GNU GPL v3 or later (gpl.txt in the
application's Contents/Resources folder), with ABSOLUTELY NO WARRANTY. Third-party components and
their licences: Contents/Resources/licenses/README.md

The complete source code of this version is published next to this package, in the release
v@VERSION@ at https://github.com/ganzziani/xscopes-qt/releases/tag/v@VERSION@ : the "Source
code" archives of that release (the application and the scripts that build this package), the
libusb source, and links to the sources of the Qt @QTVER@ libraries it ships with.
