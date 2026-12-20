# Windows 11 x64

Follow the [quick start](../README.md). The installer uses the [Windows Update Agent](https://learn.microsoft.com/en-us/windows/win32/wua_sdk/searching--downloading--and-installing-updates) and the update service configured on your PC. Keep driver-manifest.json beside the BAT. It provides the search filter. Available versions depend on your hardware and update policies.

Enter numbers such as `1,3` to select items, or press Enter to cancel. Choose one version per device. Review license prompts and confirm installation. The script skips entries marked as firmware, BIOS or UEFI and updates that may require interactive setup. Review all titles before approving.

Result code 2 in install-session.log means success. If the search fails, check Windows Update in Settings and complete pending restarts. If the scan offers nothing but the checker still reports missing devices, open [DRIVER_LINKS.html](DRIVER_LINKS.html) and match the hardware IDs against Acer's Windows 11 packages. Use Acer's Applications section for NitroSense and Quick Access when available.
