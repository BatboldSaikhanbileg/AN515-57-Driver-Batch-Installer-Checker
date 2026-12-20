# Acer Nitro 5 AN515-57 driver tools

Check for missing drivers, review device errors and install drivers online on Windows 10, Windows 11 or Linux on x86-64. This is an independent project. The repository contains scripts and download references only.

| Standalone installer | Target system |
| --- | --- |
| [Windows 10 BAT](Windows10/AN515-57_Install_Drivers.bat) | [Windows 10 x64 guide](Windows10/) |
| [Windows 11 BAT](Windows11/AN515-57_Install_Drivers.bat) | [Windows 11 x64 guide](Windows11/) |
| [Universal Linux script](Linux/AN515-57_Install_Drivers.sh) | [Distribution matrix and instructions](Linux/) |
| [Ubuntu shell script](Ubuntu/AN515-57_Install_Drivers.sh) | [Ubuntu and derivatives guide](Ubuntu/) |

## Linux

Choose the universal script for automatic distribution detection. In the Linux directory, run the following as a normal user.

```bash
bash AN515-57_Install_Drivers.sh --check
bash AN515-57_Install_Drivers.sh
```

The first command scans only. The second offers supported repairs through APT, pacman, DNF or Zypper. NixOS and recognized image-based systems receive scan results and guidance only. See the [compatibility table](Linux/README.md) for graphics support and limitations. The dedicated Ubuntu version remains available.

## Windows

Choose the BAT for your OS and use GitHub’s **Download raw file** button. Each installer runs independently and targets the i5-11400H / RTX 3060 configuration. A normal launch scans locally. **Run as administrator** to review and install missing drivers reported under Code 28. Only approved matches download from Acer. For NitroSense and Quick Access, see [Acer support](https://www.acer.com/us-en/support/product-support/AN515-57/downloads).

### Windows quick start

1. Choose **Code → Download ZIP** on GitHub and extract everything to a short, writable path. Open the folder for your Windows version.
2. Run `AN515-57_Check_Missing_Drivers.bat`. Review the text report before installing anything.
3. Back up your work, connect AC power and ensure you have internet access. Right-click `AN515-57_Install_Drivers.bat` and choose **Run as administrator**.
4. Review the prompts. Restart manually when finished and run the checker again.

Both Windows installers require Windows PowerShell and WMI. Modified Windows installations may lack required components. If networking is unavailable, restore connectivity first using the matching network driver from Acer.

### Reading the Windows report

**Code 28** means Windows reports a missing driver. Other codes can indicate disabled devices, hardware faults or configuration problems. Priorities are estimates. A clean scan does not establish that every driver is current. The checker cannot detect missing apps.

Reports are saved beside the checker or in the temporary folder. Remove device identifiers and personal information before posting an issue. Include the Windows build, affected device, error code and relevant log lines.
