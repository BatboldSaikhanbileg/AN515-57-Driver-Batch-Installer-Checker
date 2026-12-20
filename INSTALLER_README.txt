ACER NITRO AN515-57 - WINDOWS 10 x64 INSTALLER LAUNCHER

1. Extract this ZIP anywhere on your Acer Nitro AN515-57.
2. Connect AC power and back up your files. Right-click AN515-57_Install_Drivers.bat
   and choose Run as administrator for installation. Select option 1.
3. The script downloads the recommended official Acer ZIP packages, verifies
   each SHA-256, extracts each, and launches the exact Acer setup sequentially.
   Complete any prompts. Choose restart later where offered. Restart manually
   at the end and check Device Manager.
4. Option 3 downloads all 30 archives without installing. Select option 2
   afterwards if you want to run the installations with no internet.
5. The script can reuse Acer ZIPs already in the matching folder (e.g. those
   in the earlier Driver Starter pack) or alongside the BAT. To reuse that
   pack, extract it next to this BAT or put the BAT inside its driver folder.

The BAT includes official Acer links and exact archive checksums, but this
small ZIP does NOT contain the several-gigabyte installers themselves. It
downloads them from Acer. DRIVER_LINKS.html is a manual download fallback.
The installer needs PowerShell or curl.exe to download, PowerShell or tar.exe
to extract, PowerShell or certutil.exe to check hashes, and administrator
rights to install. If you have no network driver, use the pre-downloaded
Ethernet/Wi-Fi ZIP from the Driver Starter pack first.

Recommended packages include chipset, Serial IO, Intel Management Engine
(Acer labels the archive Turbo Boost; its actual setup is SetupME.exe),
thermal management, GNA, wired/wireless network, Bluetooth, airplane mode,
both touchpad INFs (Windows selects matching hardware), Intel graphics, RTX
3060, Realtek audio, NitroSense and Quick Access. The script excludes the
older alternate Intel graphics and legacy GeForce Experience from execution.
It asks before including optional utilities, RST/VMD and Thunderbolt.
No BIOS updates, no forced restart, no unsigned-driver bypass, no arbitrary
executables are launched. Installer success is not guaranteed by a return
code; check Device Manager after restarting.

Tiny10 may lack services/AppX/Store/runtimes required by Acer utilities.
The script was statically validated against all 30 real Acer archives, but
was not executed in Windows. Acer OEM graphics binaries are older than
current GPU drivers. No drivers have been installed on your PC by us.
