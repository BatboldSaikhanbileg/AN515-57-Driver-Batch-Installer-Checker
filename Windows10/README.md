# Acer Nitro 5 AN515-57 • Windows 10 x64

Save [AN515-57_Install_Drivers.bat](AN515-57_Install_Drivers.bat) using **Download raw file** on GitHub. It works on its own. It targets the i5-11400H, RTX 3060 and Killer networking configuration.

## Scan and repair

1. Save the BAT in a short writable path such as `C:\Acer`. Double-click for a local scan or choose **Run as administrator** to scan and install.
2. Review devices with **Code 28** and matching Acer packages. Unknown devices are left for manual review. A clean scan downloads nothing.
3. Press Enter for all matches, type comma-separated package numbers for a subset, or enter Q to cancel. Review the total download size. Enter **Y** to approve downloading and installing.
4. Finish the vendor setup prompts and defer restarts where possible. Restart manually and scan again. Additional devices can appear after a parent driver is installed.

Connect AC power and back up your files before installation. Internet access is needed for downloads. If networking is missing, use a temporary connection such as USB tethering.

## What the scan covers

The embedded catalog has 15 packages for chipset, Management Engine, Serial IO, thermal management, GNA, Ethernet, Wi-Fi, Bluetooth, airplane mode, ELAN and Synaptics touchpads, Intel and NVIDIA graphics, audio and Thunderbolt. The BAT compares Windows hardware and compatible IDs with a fixed list. Windows and vendor setup determine actual compatibility.

The Management Engine mapping uses the Tiger Lake-H controller ID 43E0. Acer labels the archive Turbo Boost and supplies SetupME.exe. Confirm your hardware before approving any match. When Serial IO and touchpad drivers are both missing, select Serial IO first or include both. The launcher defers touchpad setup if a selected Serial IO installation fails.

Working devices, outdated drivers, generic drivers with no reported error and other problem codes are outside the automated scan. Run [the detailed checker](AN515-57_Check_Missing_Drivers.bat) for other issues and priority estimates. Use [the manual catalog](DRIVER_LINKS.html) for NitroSense, Quick Access, storage drivers and additional utilities. Check [Acer support](https://www.acer.com/pl-pl/support/product-support/AN515-57/downloads) for unmatched devices and newer releases.

## Troubleshooting

The BAT needs Windows PowerShell, WMI and a working download method. It tries CIM first and falls back to Get-WmiObject. Modified builds such as Tiny10 may lack required components.

Each approved run creates a dated folder under `AN515-57_Windows10_x64_Drivers` beside the BAT. Check `install-session.log` in the parent folder. Each archive must match the expected size and SHA-256 before extraction. Never run a partial download. After setup and a restart, you can delete the generated folder to reclaim space.

[driver-manifest.json](driver-manifest.json) mirrors the embedded repair catalog. Editing the JSON alone does not change the BAT. The HTML guide also includes manual-only packages.
