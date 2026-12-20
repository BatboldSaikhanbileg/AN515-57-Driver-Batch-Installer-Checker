#!/usr/bin/env bash
# Acer Nitro 5 AN515-57 Linux driver check and optional package installation.
# Python reads the embedded program on fd 3 so interactive prompts retain stdin.
set -eu
export PATH="/usr/sbin:/usr/bin:/sbin:/bin:/run/current-system/sw/bin:$PATH"
if ! command -v python3 >/dev/null; then
    echo "Python 3.8+ is required. On NixOS use nix shell nixpkgs#python3 and run again." >&2
    exit 1
fi
exec python3 -I /dev/fd/3 "$@" 3<<'AN515_PYTHON'
"""Check an Acer Nitro AN515-57 and optionally install matching Linux packages."""
import argparse
import os
import platform
import re
import shutil
import subprocess
import sys
from pathlib import Path

os.environ.update(PATH='/usr/sbin:/usr/bin:/sbin:/bin:/run/current-system/sw/bin', LC_ALL='C')
SYS = Path('/sys')
FW = Path('/lib/firmware')
KERNEL = platform.release()
OS_FILE = Path('/etc/os-release')
if not FW.exists():
    FW = Path('/usr/lib/firmware')

def text(path):
    try:
        return path.read_text(errors='replace').strip()
    except OSError:
        return ''

def query(*args):
    try:
        p = subprocess.run(args, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL,
                           text=True, errors='replace', timeout=60)
        return p.stdout.strip() if p.returncode == 0 else ''
    except (OSError, subprocess.TimeoutExpired):
        return ''

# Package names in order: Wi-Fi, Bluetooth, Ethernet, graphics, Intel audio.
PACKAGES = {
    'ubuntu': ('linux-firmware-intel-wireless linux-firmware',
               'linux-firmware-intel-wireless linux-firmware',
               'linux-firmware-realtek linux-firmware',
               'linux-firmware-intel-graphics linux-firmware', 'firmware-sof-signed'),
    'debian': ('firmware-iwlwifi', 'firmware-iwlwifi', 'firmware-realtek',
               'firmware-intel-graphics firmware-misc-nonfree', 'firmware-sof-signed'),
    'arch': ('linux-firmware-intel linux-firmware', 'linux-firmware-intel linux-firmware',
             'linux-firmware-realtek linux-firmware', 'linux-firmware-intel linux-firmware', 'sof-firmware'),
    'fedora': ('iwlwifi-mvm-firmware linux-firmware', 'linux-firmware',
               'realtek-firmware linux-firmware', 'intel-gpu-firmware linux-firmware', 'alsa-sof-firmware'),
    'suse': ('kernel-firmware-iwlwifi kernel-firmware-all', 'kernel-firmware-bluetooth kernel-firmware-all',
             'kernel-firmware-realtek kernel-firmware-all', 'kernel-firmware-i915 kernel-firmware-all', 'sof-firmware'),
}
TOOLS = {'ubuntu': ('apt-get','apt-cache','dpkg-query'), 'debian': ('apt-get','apt-cache','dpkg-query'),
         'arch': ('pacman',), 'fedora': ('dnf','rpm'), 'suse': ('zypper','rpm')}
GUIDES = {
    'bazzite': 'Check the installed image and NVIDIA variant at https://docs.bazzite.gg/ before updating.',
    'steamos': 'Use SteamOS system updates. Leave the read-only system partition enabled.',
    'nixos': 'Review hardware.enableRedistributableFirmware and services.xserver.videoDrivers in your NixOS configuration. See https://wiki.nixos.org/wiki/NVIDIA.',
    'atomic': 'Review rpm-ostree status and use the system update workflow for your image. No package layering performed.',
    'image': 'Use the image or transactional update mechanism supplied by your distribution.',
    'unknown': 'Use the distribution hardware manager. No compatible installation backend selected.',
}
FAMILY = 'unknown'
DISTRO = ''
ENABLED = False

def detect(fields, immutable=False):
    key = fields.get('ID','').lower()
    family = set(fields.get('ID_LIKE','').lower().split()) | {key}
    variant = fields.get('VARIANT_ID','').lower()
    if key in ('nixos','steamos','bazzite'):
        return key
    if key in ('silverblue','kinoite') or variant in ('silverblue','kinoite','sericea','onyx','sway-atomic','budgie-atomic','cosmic-atomic'):
        return 'atomic'
    if immutable or key in ('bluefin','aurora','endless','vanilla','blendos','chimeraos','aeon','kalpa','fedora-coreos') or 'microos' in key or variant in ('coreos','iot'):
        return 'image'
    if key in ('linuxmint','lmde') and 'ubuntu' not in family and not fields.get('UBUNTU_CODENAME'):
        return 'debian'
    if 'ubuntu' in family or fields.get('UBUNTU_CODENAME'):
        return 'ubuntu'
    if family & {'debian','kali','mx','mxlinux','devuan'}:
        return 'debian'
    if family & {'arch','archlinux','manjaro','cachyos','endeavouros','garuda'}:
        return 'arch'
    if family & {'fedora','nobara'}:
        return 'fedora'
    if 'opensuse' in family or key in ('opensuse-leap','opensuse-tumbleweed','opensuse-slowroll'):
        return 'suse'
    return 'unknown'

def target():
    global FAMILY, DISTRO, ENABLED
    fields = {}
    for line in text(OS_FILE).splitlines():
        key, sep, value = line.partition('=')
        if sep:
            fields[key] = value.strip('"').strip("'")
    model = text(SYS / 'class/dmi/id/product_name')
    print('System:', fields.get('PRETTY_NAME','unknown'), '|', model or 'unknown model', '|', KERNEL)
    if platform.machine() != 'x86_64' or not re.search(r'\bAN515-57(?:$|[^a-z0-9])', model, re.I):
        raise RuntimeError('Only the Acer AN515-57 on x86-64 is supported.')
    DISTRO = fields.get('ID','').lower()
    image = any(Path(path).exists() for path in ('/run/ostree-booted','/usr/lib/bootc','/run/bootc','/usr/sbin/transactional-update'))
    FAMILY = detect(fields, image)
    ENABLED = FAMILY in TOOLS and all(shutil.which(x) for x in TOOLS[FAMILY])
    if Path('/.dockerenv').exists() or Path('/run/.containerenv').exists() or os.environ.get('container'):
        ENABLED = False
        print('Container detected. Run on the host for repairs.')
    if ENABLED:
        print('Package manager:', TOOLS[FAMILY][0], '| Family:', FAMILY)
    else:
        print('Scan only.', GUIDES.get(FAMILY, 'Required package tools unavailable.'))

def installed(pkg):
    if FAMILY in ('ubuntu','debian'):
        return query('dpkg-query','-W','-f=' + chr(36) + '{db:Status-Status}',pkg) == 'installed'
    if FAMILY == 'arch':
        return query('pacman','-Qq',pkg) == pkg
    return query('rpm','-q','--qf','%{NAME}',pkg) == pkg

def candidate(pkg):
    if FAMILY in ('ubuntu','debian'):
        match = re.search(r'Candidate:\s+(\S+)', query('apt-cache','policy',pkg))
        return bool(match and match[1] != '(none)')
    if FAMILY == 'arch':
        return bool(query('pacman','-Si',pkg))
    if FAMILY == 'fedora':
        return pkg in query('dnf','-q','--cacheonly','repoquery','--available','--queryformat','%{name}',pkg).splitlines()
    if FAMILY == 'suse':
        result = query('zypper','--non-interactive','--no-refresh','search','--match-exact','--type','package',pkg)
        return any(pkg in [s.strip() for s in line.split('|')] for line in result.splitlines() if '|' in line)
    return False

def driver(dev):
    link = dev / 'driver'
    return link.resolve().name if link.is_symlink() else ''

def host_help():
    if FAMILY == 'nixos':
        print('NixOS review: inspect the following options in your existing system configuration.')
        print('  hardware.enableRedistributableFirmware = true;')
        print('  services.xserver.videoDrivers = [ "nvidia" ];  # only for the NVIDIA stack')
        print('For hybrid graphics, check PRIME bus IDs and hardware.nvidia.open before rebuilding.')
        print('The script never rewrites configuration.nix or runs nixos-rebuild.')
    elif FAMILY == 'atomic':
        print('Review the booted deployment with rpm-ostree status. Use the image update workflow.')
    elif FAMILY == 'bazzite':
        print('Check the NVIDIA image variant in the Bazzite rebase guide before changing images.')
    elif FAMILY == 'steamos':
        print('Check Settings > System for updates. Avoid installing Arch driver packages on the host.')
    elif FAMILY == 'fedora':
        print('DNF checks use cached repository data only. Missing cache can hide packages.')
    elif FAMILY == 'arch':
        print('pacman uses the existing sync database. Use your normal full system update workflow first.')

class Scan:
    def __init__(self):
        self.plan = {}
        self.review = 0

    def warn(self, msg):
        self.review += 1
        print('  REVIEW:', msg)

    def offer(self, pkg, why):
        if installed(pkg):
            self.warn(pkg + ' already installed. Check kernel logs and reboot status.')
        elif candidate(pkg):
            self.plan.setdefault(pkg, []).append(why)
        else:
            self.warn('No locally indexed candidate for ' + pkg + '. Check repository settings and package lists.')

    def firmware(self, index, why):
        if not ENABLED:
            self.warn(why + '. Inspect firmware through the host OS.')
            return
        choices = PACKAGES[FAMILY][index].split()
        for pkg in choices:
            if installed(pkg) or candidate(pkg):
                self.offer(pkg, why)
                return
        self.warn(why + '. No cached candidate for ' + ' or '.join(choices) + '. Check repository metadata.')

    def nvidia(self, device):
        if not ENABLED:
            return
        if (SYS / 'module/nvidia').exists() or query('modinfo','-F','filename','nvidia'):
            self.warn('NVIDIA module exists. Check Secure Boot, kernel logs and pending reboot.')
            return
        if FAMILY == 'ubuntu':
            self.ubuntu_gpu()
            return
        if device not in ('2520','2560'):
            self.warn('Automatic NVIDIA selection outside Ubuntu targets the RTX 3060 Laptop GPU only.')
            return
        why = 'Unbound RTX 3060 Laptop GPU. Review kernel compatibility and Secure Boot before installing.'
        if FAMILY == 'arch':
            base = text(Path('/usr/lib/modules') / KERNEL / 'pkgbase')
            if DISTRO == 'manjaro':
                self.warn('Use Manjaro Settings Manager or mhwd for the hybrid graphics profile.')
            elif base in ('linux','linux-lts'):
                self.offer('nvidia-open' if base == 'linux' else 'nvidia-open-lts', why)
            elif (Path('/usr/lib/modules') / KERNEL / 'build/Makefile').exists():
                self.offer('nvidia-open-dkms', why)
            else:
                self.warn('Custom kernel. Check matching kernel headers and the distribution GPU manager.')
        elif FAMILY == 'debian':
            if (Path('/lib/modules') / KERNEL / 'build/Makefile').exists():
                self.offer('nvidia-driver', why)
            else:
                self.warn('Install matching kernel headers first. Check non-free repository availability.')
        elif FAMILY == 'fedora':
            if DISTRO == 'nobara':
                self.warn('Use the Nobara Driver Manager for NVIDIA graphics.')
            else:
                self.offer('akmod-nvidia', why + ' Allow the module build to finish before rebooting.')
        elif FAMILY == 'suse':
            self.warn('Use the openSUSE NVIDIA guide for the matching kernel module and userspace packages: https://en.opensuse.org/SDB:NVIDIA')

    def ubuntu_gpu(self):
        if not shutil.which('ubuntu-drivers'):
            self.offer('ubuntu-drivers-common', 'NVIDIA detection tool missing. Rerun after installing it.')
            return
        output = query('ubuntu-drivers', 'devices')
        picks = set()
        for line in output.splitlines():
            match = re.match(r'^\s*driver\s*:\s*(nvidia-driver-[0-9]+(?:-open)?)\s+-', line)
            if match and 'recommended' in line.split() and 'third-party' not in line:
                picks.add(match[1])
        if len(picks) == 1:
            self.offer(picks.pop(), 'Unbound NVIDIA display controller. Recommended by ubuntu-drivers.')
        else:
            self.warn('No unique desktop NVIDIA recommendation. Review Additional Drivers.')

    def missing(self, dev, label, vendor, kind, expected):
        self.warn(label + ' has no bound driver.')
        if vendor == '10de' and kind.startswith('03'):
            self.nvidia(text(dev / 'device')[2:].lower())
            return
        if label == 'Storage':
            print('  Storage requires manual review. Leave VMD and SATA settings unchanged.')
        if not expected:
            return
        module = query('modinfo', '-F', 'filename', expected)
        extra = 'linux-modules-extra-' + KERNEL
        if (ENABLED and FAMILY == 'ubuntu' and not module and shutil.which('modinfo') and KERNEL.endswith('-generic')
                and re.fullmatch(r'[0-9][0-9.]+-[0-9]+-generic', KERNEL)
                and not installed(extra) and candidate(extra)):
            self.offer(extra, label + ' has no driver and modinfo cannot find ' + expected +
                       '. Optional kernel modules may help.')
        elif module:
            self.warn(expected + ' is present. Check kernel logs or module blacklists.')
        if expected == 'iwlwifi' and not any(FW.glob('**/iwlwifi-*.ucode*')):
            self.firmware(0, 'Intel Wi-Fi firmware files absent')
        if expected == 'r8169' and not any((FW / 'rtl_nic').glob('rtl*.fw*')):
            self.firmware(2, 'Realtek Ethernet firmware files absent')
        if expected == 'i915' and not any((FW / 'i915').glob('tgl*.bin*')):
            self.firmware(3, 'Tiger Lake graphics firmware absent')
        if expected == 'snd_sof_pci_intel_tgl' and not any((FW / 'intel').glob('sof*/**/*tgl*.ri*')):
            self.firmware(4, 'Unbound Intel audio and missing Tiger Lake SOF firmware')

    def run(self):
        pci = sorted((SYS / 'bus/pci/devices').glob('*'))
        if not pci or not any(text(x / 'class') for x in pci):
            raise RuntimeError('PCI inventory unavailable. No conclusion about driver health.')
        seen = set()
        print('PCI devices and bound drivers')
        for dev in pci:
            vendor = text(dev / 'vendor')[2:].lower()
            device = text(dev / 'device')[2:].lower()
            kind = text(dev / 'class')[2:6].lower()
            if not vendor or not device or not kind:
                self.warn('Incomplete PCI information for ' + dev.name)
                continue
            expected = None
            if kind.startswith('03'):
                label = {'10de':'NVIDIA graphics','8086':'Intel graphics'}.get(vendor,'Graphics')
                if vendor == '8086':
                    expected = 'i915'
            elif kind == '0280':
                label = 'Wireless network'
                if vendor == '8086':
                    expected = 'iwlwifi'
            elif kind == '0200':
                label = 'Ethernet'
                if vendor == '10ec':
                    expected = 'r8169'
            elif kind in ('0401','0403','0480'):
                label = 'Audio'
                if vendor == '8086' and device == '43c8':
                    expected = 'snd_sof_pci_intel_tgl'
            elif kind.startswith('01'):
                label = 'Storage'
            elif kind in ('0c03','0c05','0780','1180','0c80'):
                label = {'0c03':'USB','0c05':'SMBus','0780':'Communication controller',
                         '1180':'Platform controller','0c80':'Serial bus'}[kind]
            else:
                continue
            seen.add(label)
            active = driver(dev)
            print(' ', label, vendor + ':' + device, '-', active or 'unbound')
            if active == 'nouveau':
                print('  Nouveau is active. No automatic driver switch.')
            elif active in ('iwlwifi','r8169') and not any((dev / 'net').glob('*')):
                self.warn(label + ' module bound but no network interface visible.')
                if active == 'iwlwifi' and not any(FW.glob('**/iwlwifi-*.ucode*')):
                    self.firmware(0, 'No Intel Wi-Fi firmware files found')
                elif active == 'r8169' and not any((FW / 'rtl_nic').glob('rtl*.fw*')):
                    self.firmware(2, 'No Realtek NIC firmware files found')
            elif not active:
                self.missing(dev, label, vendor, kind, expected)
        for label in ('Intel graphics','NVIDIA graphics','Wireless network','Ethernet','Audio'):
            if label not in seen:
                self.warn(label + ' not visible. Check firmware settings or power state.')
        bt = [d for d in (SYS / 'bus/usb/devices').glob('*:*')
              if text(d / 'bInterfaceClass') == 'e0' and text(d / 'bInterfaceSubClass') == '01'
              and text(d / 'bInterfaceProtocol') == '01']
        if not bt:
            self.warn('Bluetooth USB interface not visible. Check airplane mode and rfkill.')
        for dev in bt:
            active = driver(dev)
            print('  Bluetooth -', active or 'unbound')
            if not active:
                self.missing(dev, 'Bluetooth', '', '', 'btusb')
                if text(dev.resolve().parent / 'idVendor') == '8087' and not any((FW/'intel').glob('ibt-*.sfi*')):
                    self.firmware(1, 'Intel Bluetooth firmware absent')
        inputs = [text(x) for x in (SYS / 'class/input').glob('input*/name')]
        if any('touchpad' in x.lower() for x in inputs):
            print('  Touchpad input detected')
        else:
            self.warn('No input named touchpad. Check I2C HID and touchpad settings.')
        if shutil.which('mokutil'):
            state = query('mokutil','--sb-state')
            if state:
                print(state.splitlines()[0])
        print('Review items:', self.review, '| Package candidates:', len(self.plan))
        for n, (pkg, reasons) in enumerate(self.plan.items(), 1):
            print('  [%d] %s - %s' % (n, pkg, ' / '.join(reasons)))

def native_repair(names):
    if FAMILY == 'arch':
        cmd = ['pacman','-S','--needed'] + names
        print('Use a fully updated system. This script never refreshes pacman databases separately.')
        summary = query('pacman','-Sp','--needed','--print-format','%n %v %s',*names)
        if not summary:
            raise RuntimeError('pacman could not resolve the transaction from its local database.')
        print('Package, version, bytes where available:')
        print(summary)
    elif FAMILY == 'fedora':
        cmd = ['dnf','install'] + names
    elif FAMILY == 'suse':
        cmd = ['zypper','install'] + names
    else:
        raise RuntimeError('No supported installer selected.')
    print('Proposed command:', ' '.join(cmd))
    print('Review dependencies, download size and changes at the package manager prompt.')
    print('Cancel if it proposes unexpected changes or removals.')
    if input('Start this transaction? [y/N] ').strip().lower() not in ('y','yes'):
        print('Cancelled.')
        return
    if os.geteuid() != 0:
        cmd.insert(0,'sudo')
    if subprocess.run(cmd).returncode:
        raise RuntimeError('Transaction cancelled or failed. Review the package manager output.')
    print('Package manager finished. Allow any kernel builds to complete, then reboot and scan again.')

def repair(plan):
    if not ENABLED or FAMILY not in TOOLS:
        raise RuntimeError('No installation backend enabled.')
    names = list(plan)
    if not names or not all(re.fullmatch(r'[a-z0-9][a-z0-9+.-]*', n) for n in names):
        raise RuntimeError('Unexpected package name.')
    answer = input('Enter for all listed packages, comma-separated numbers, or Q to cancel: ').strip()
    if answer.lower() == 'q':
        return
    if answer:
        if not re.fullmatch(r'[0-9]+(?:\s*,\s*[0-9]+)*', answer):
            raise RuntimeError('Invalid selection.')
        ids = {int(x) for x in answer.split(',')}
        if min(ids) < 1 or max(ids) > len(names):
            raise RuntimeError('Choose only listed package numbers.')
        names = [name for n,name in enumerate(names,1) if n in ids]
    if FAMILY not in ('debian','ubuntu'):
        return native_repair(names)
    cmd = ['apt-get','--no-remove','install'] + names
    preview = subprocess.run(['apt-get','-s'] + cmd[1:], stdout=subprocess.PIPE,
                             stderr=subprocess.STDOUT, text=True, errors='replace')
    print(preview.stdout)
    if preview.returncode or re.search(r'^Remv ', preview.stdout, re.M):
        raise RuntimeError('APT could not plan a repair without removals. Installation stopped.')
    if not re.search(r'^Inst ', preview.stdout, re.M):
        print('No installable changes.')
        return
    # Ask APT for download metadata only. Never fetch package files in the preview.
    uris = query('apt-get', '-o', 'Debug::NoLocking=1', '--print-uris',
                 '--download-only', '--yes', *cmd[1:])
    sizes = [int(n) for n in re.findall(r"^'[^']+'\s+\S+\s+(\d+)\s+", uris, re.M)]
    if sizes:
        print('Estimated download including dependencies: %.2f MiB' % (sum(sizes)/1048576))
    else:
        print('Download size unavailable or packages already cached.')
    print('APT may include dependencies and upgrades. Review the transaction before continuing.')
    if input('Download and install the selected packages and dependencies? [y/N] ').strip().lower() not in ('y','yes'):
        print('Cancelled.')
        return
    if os.geteuid() != 0:
        cmd.insert(0, 'sudo')
    if subprocess.run(cmd).returncode:
        raise RuntimeError('APT did not complete successfully. Check its output.')
    print('APT finished. Reboot when convenient and rerun the scan.')

def main():
    parser = argparse.ArgumentParser(prog='AN515-57_Linux.sh', description=__doc__)
    parser.add_argument('--check', action='store_true', help='scan only, without installation prompts')
    opts = parser.parse_args()
    target()
    scan = Scan()
    scan.run()
    if scan.review:
        host_help()
    if scan.review and ENABLED and not scan.plan:
        print('If packages are missing from the local cache, update using your normal distribution workflow and rescan.')
    if not scan.plan:
        print('No automatic repair proposed. Nothing downloaded.')
    elif opts.check or not sys.stdin.isatty():
        print('Scan only. No packages changed.')
    else:
        repair(scan.plan)

if __name__ == '__main__':
    try:
        main()
    except (KeyboardInterrupt, EOFError):
        print('Cancelled.')
        sys.exit(130)
    except (RuntimeError, OSError, ValueError) as error:
        print('Stopped:', error, file=sys.stderr)
        sys.exit(1)
AN515_PYTHON
