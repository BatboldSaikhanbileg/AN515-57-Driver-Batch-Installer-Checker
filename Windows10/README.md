# Windows 10 x64

Use this launcher only for an AN515-57 with the i5-11400H, RTX 3060 Laptop GPU and matching network hardware. It checks the OS and model. Confirm the components yourself before proceeding.

Follow the [quick start](../README.md). The installer downloads each selected ZIP, checks it against the embedded SHA-256 and launches the expected setup file. Finish each prompt and defer restarts where possible. The launcher offers both touchpad INFs to Windows. Leave RST/VMD and Thunderbolt disabled unless you have confirmed the hardware and storage configuration.

The manifest and [manual links](DRIVER_LINKS.html) list 30 archives including two alternatives that the launcher skips. Package paths and hashes live in the BAT. These are fixed versions and newer versions may exist. If a hash fails, check Acer for a changed package before retrying.

Downloads, extracted files and install-session.log remain under AN515-57_Windows10_x64_Drivers. Once setup and restarts are complete, you can delete this generated folder to reclaim space. Each run downloads the selected packages again.
