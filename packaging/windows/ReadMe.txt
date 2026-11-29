XScopes Interface
=================

PC software for the Gabotronics XScopes / Xprotolab oscilloscopes and the Oscilloscope Watch:
it shows the device's waveforms, controls the instrument and updates its firmware. This build
is for 64-bit Windows 10 and 11.

The device manual is online (also linked from the Start menu):
https://www.gabotronics.com/download/xscopes/xscopes-manual.pdf

Connecting
----------

The application connects to the device when it starts. If the device was plugged in later,
press "Connect" in the Options tab. No driver has to be installed: Windows sets up the
device by itself.

If it does not connect over USB, the firmware in the device is probably older and Windows
did not set it up. Install the WinUSB driver for it with Zadig (https://zadig.akeo.ie/),
then press "Connect" again.

To use a serial port instead, choose "Serial port" and the port in the Options tab.

Firmware updates
----------------

Press "UPGRADE FIRMWARE" in the Options tab; no other tool is needed. While the device is
connected, it starts its bootloader by itself. XScopes/Xprotolab units with older firmware
cannot: hold the K1 button while powering the device on instead. The update window tells you
what to do.

If the update window says that Windows gave the bootloader a driver this application cannot
use, install WinUSB for it with Zadig (https://zadig.akeo.ie/). That is usually Atmel's
libusb0 driver, which Windows Update installs by itself. With the bootloader running:

  1. In Zadig's Options menu, check "List All Devices".
  2. Pick the device whose USB ID is 03EB 2FE4 (XScopes/Xprotolab) or 03EB 2FEC (Watch).
  3. Choose WinUSB and press "Replace Driver" (or "Install Driver").

Windows keeps this driver per USB port: on another port, or if the update stops working on
the same port later, run Zadig again.

Uninstalling
------------

Use "Installed apps" in Windows Settings, or "Uninstall XScopes Interface" in the Start
menu. It asks whether to remove your settings as well.

If Windows Security reports "Trojan:Win32/Bearfoos.A!ml" for uninstall.exe, that is a false
positive on the unsigned uninstaller. Restore the file from Windows Security > Protection
history and run it, or delete the application folder by hand.

License and source code
-----------------------

Copyright (C) 2013-2026 Gabotronics. Free software under the GNU GPL v3 or later (gpl.txt),
with ABSOLUTELY NO WARRANTY. Third-party components and their licences: licenses\README.md

The complete source code of this version is published next to this installer, in the
release v@VERSION@ at https://github.com/ganzziani/xscopes-qt/releases/tag/v@VERSION@ :
the "Source code" archives of that release (the application and the scripts that build this
installer), and the sources of the Qt @QTVER@ and libusb 1.0.30 libraries it ships with.
