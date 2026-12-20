# Acer Nitro 5 AN515-57 • Windows 11 x64

Save [AN515-57_Install_Drivers.bat](AN515-57_Install_Drivers.bat) using **Download raw file** on GitHub. This one file contains the scanner, Acer links and installation instructions. No separate manifest or checker is required.

## Scan and repair

1. Save the BAT in a short writable path such as `C:\Acer`. Run normally for a scan only, or right-click and choose **Run as administrator** to scan and install.
2. Review the devices reporting **Code 28** (driver missing). The BAT lists matched packages and their sizes. Unknown devices are shown for manual review.
3. Press Enter to select all matches, type comma-separated package numbers for a subset, or enter Q to cancel. Review the combined size. Only **Y** at the final prompt starts downloads and installation.
4. Finish the Acer setup prompts. Restart manually and scan again. Installing a parent driver can make additional devices visible.

The scan runs locally. No matches means no downloads. Connect AC power and back up work before installation. Internet access is required for downloads. If networking is missing, use a temporary connection such as USB tethering.

## Coverage and limits

The BAT targets the AN515-57 with Intel graphics, RTX 3060 and Killer networking. It checks Windows Plug and Play hardware and compatible IDs against IDs extracted from Acer driver packages. It downloads each matched package once, in dependency order. A match is a candidate. Windows and vendor setup determine actual compatibility.

- The catalog covers chipset, Management Engine, Serial IO, thermal management, GNA, wired and wireless networking, Bluetooth, airplane mode, ELAN and Synaptics touchpads, Intel and NVIDIA graphics, Realtek audio and Thunderbolt.
- Intel graphics uses the Intel PCI display class and checks archive size. It submits only the display INF to Windows PnPUtil for signature and compatibility checks. The other 14 packages use pinned SHA-256 hashes and expected sizes.
- Working devices, outdated drivers, generic drivers with no error, software utilities and problems other than Code 28 are outside the automated scan. Use the [detailed checker](AN515-57_Check_Missing_Drivers.bat) for other issues and priority estimates.
- For unmatched devices, storage controllers, other GPU variants or apps such as NitroSense, use [Acer support](https://www.acer.com/us-en/support/product-support/AN515-57/downloads). Never change storage mode to resolve a missing driver.

## Files and troubleshooting

The BAT requires Windows PowerShell, CIM and Windows 11 x64. It saves installation files in a dated folder under `AN515-57_Windows11_x64_Drivers` beside the BAT. Check `install-session.log` there for failures. Do not execute partial downloads. After setup and a restart, you can delete the generated folder to reclaim space.

[DRIVER_LINKS.html](DRIVER_LINKS.html) and [driver-manifest.json](driver-manifest.json) mirror the embedded catalog for manual use. Editing them alone does not change the BAT.
