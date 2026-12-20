# Linux driver scan and repair

For Acer Nitro 5 AN515-57 laptops on x86-64 Linux. The main script works independently. It uses Bash, Python 3.8 or newer, Linux sysfs and the system package manager. Run on the laptop itself as a normal user.

## Run

Open a terminal in this directory. The first command scans only. The second offers repairs after scanning.

```bash
bash AN515-57_Install_Drivers.sh --check
bash AN515-57_Install_Drivers.sh
```

The standalone download uses the name `AN515-57_Linux.sh` and accepts the same options. For a text report, keep the installer beside the checker and run `bash AN515-57_Check_Missing_Drivers.sh` in a writable folder.

## Distribution support

These are intended workflows based on local OS identification and tools. Detection and command routing were tested with fixtures. Actual laptop and distribution installations remain unverified.

| System | Installation route | NVIDIA handling for an unbound GPU |
| --- | --- | --- |
| Ubuntu, Ubuntu-based Mint, compatible derivatives | APT | Unique recommended desktop package from ubuntu-drivers |
| Debian, LMDE, Kali, MX | APT | nvidia-driver if matching kernel headers and repository candidate exist |
| Arch, EndeavourOS, Garuda, CachyOS | pacman | nvidia-open for standard linux, nvidia-open-lts for linux-lts, DKMS candidate for custom kernels with headers |
| Manjaro | pacman firmware | Use Manjaro Settings Manager or mhwd |
| Fedora | DNF | akmod-nvidia if already available in configured repositories |
| Nobara | DNF firmware | Use Nobara Driver Manager |
| openSUSE Leap and Tumbleweed | Zypper firmware | Follow the openSUSE NVIDIA guide for matching kernel and userspace packages |
| Silverblue, Kinoite, Bazzite, SteamOS, other recognized image systems | Scan and host guidance | Use the appropriate host image or update workflow |
| NixOS | Scan and configuration guidance | Review GPU options and PRIME configuration before rebuilding |
| Other or unrecognized distributions | Scan only when prerequisites are present | Manual review |

Outside Ubuntu, automated NVIDIA recommendations target RTX 3060 Laptop IDs 2520 and 2560. An active driver such as Nouveau is left in place. If a driver module exists but fails to bind, check kernel logs, pending reboots and Secure Boot before changing packages.

## What happens during repair

1. The script checks DMI, architecture, distribution metadata, PCI and USB bindings, and touchpad input visibility. Missing hardware, unbound devices and absent firmware files are clues. A scan cannot prove every device works.
2. It checks local package data for missing firmware affecting Intel wireless, Bluetooth, Intel graphics, Realtek Ethernet or Intel SOF audio. Ubuntu may also offer the matching extra kernel modules package. Storage changes are always manual.
3. Review the reasons. Press Enter for all listed packages, type comma-separated numbers for a subset or enter Q to cancel. APT simulates the transaction and rejects removals. Pacman previews package details. DNF and Zypper show their transaction details when the manager starts.
4. Type Y to start the selected transaction. Review any native package manager prompts, including dependency changes. Cancel unexpected removals or replacements. The script uses sudo when required. It never adds repositories, changes boot options, flashes firmware or reboots the laptop.
5. Complete any kernel module builds or signing prompts, reboot manually and rescan.

No package downloads occur during the local scan. A missing or stale package cache can hide candidates, especially on DNF. Use your distribution’s normal update workflow, then retry. On Arch-based systems keep the system fully updated. If the laptop has no network connection, try USB tethering first.

## Reference and tests

[Driver resources](DRIVER_LINKS.html) lists distribution documentation. [Firmware package map](driver-manifest.json) documents the embedded choices in search order. Editing the JSON alone does not affect the script.

Run `python3 test_scan.py` from this folder to exercise simulated hardware and package transactions. No package installation is performed by the tests.
