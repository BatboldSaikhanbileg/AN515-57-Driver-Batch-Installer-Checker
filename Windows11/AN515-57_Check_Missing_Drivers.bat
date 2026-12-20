@echo off
setlocal EnableExtensions DisableDelayedExpansion
title AN515-57 Windows 11 Driver Health Check
set "DRIVER_AUDIT_SELF=%~f0"
set "DRIVER_AUDIT_REPORT=%~dp0AN515-57_Driver_Report_%RANDOM%%RANDOM%.txt"
echo Acer Nitro AN515-57 Driver Check
echo Read-only scan. Nothing will be installed or removed.
echo.
(echo Starting driver scan...) > "%DRIVER_AUDIT_REPORT%" 2>nul
if errorlevel 1 set "DRIVER_AUDIT_REPORT=%TEMP%\AN515-57_Driver_Report_%RANDOM%%RANDOM%.txt"
where powershell.exe >nul 2>nul
if errorlevel 1 goto fallback
powershell.exe -NoProfile -Command "$ErrorActionPreference='Stop'; $s=Get-Content -LiteralPath $env:DRIVER_AUDIT_SELF -Raw; $mark='#--EMBEDDED-POWERSHELL--#'; $pos=$s.LastIndexOf($mark); if($pos -lt 0){exit 2}; & ([ScriptBlock]::Create($s.Substring($pos+$mark.Length)))"
if errorlevel 1 goto fallback
goto show_report

:fallback
echo Detailed PowerShell/WMI scan unavailable. Attempting raw PnPUtil report.
echo WARNING: raw output does not assign priority and may contain device instance IDs.
>>"%DRIVER_AUDIT_REPORT%" echo.
>>"%DRIVER_AUDIT_REPORT%" echo FALLBACK: PowerShell/WMI unavailable or failed.
>>"%DRIVER_AUDIT_REPORT%" echo Raw PnPUtil output follows. Importance cannot be determined automatically.
>>"%DRIVER_AUDIT_REPORT%" echo Review any device instance IDs before sharing this fallback report.
where pnputil.exe >nul 2>nul
if errorlevel 1 goto fallback_wmic
pnputil.exe /enum-devices /connected /problem >>"%DRIVER_AUDIT_REPORT%" 2>&1
if not errorlevel 1 goto show_report
:fallback_wmic
where wmic.exe >nul 2>nul
if errorlevel 1 goto no_scan
>>"%DRIVER_AUDIT_REPORT%" echo WMIC problem device listing:
wmic.exe path Win32_PnPEntity where "ConfigManagerErrorCode != 0 and ConfigManagerErrorCode != 45" get Name,PNPClass,ConfigManagerErrorCode,HardwareID /format:list >>"%DRIVER_AUDIT_REPORT%" 2>&1
if not errorlevel 1 goto show_report
:no_scan
>>"%DRIVER_AUDIT_REPORT%" echo Scan unavailable. No conclusion about driver health can be made.

:show_report
echo.
echo Report saved to:
echo "%DRIVER_AUDIT_REPORT%"
if exist "%DRIVER_AUDIT_REPORT%" (
  where notepad.exe >nul 2>nul
  if not errorlevel 1 start "" notepad.exe "%DRIVER_AUDIT_REPORT%"
) else (
  echo Report could not be written. Try a writable folder.
)
echo.
echo You can share the TXT report for identification of the missing drivers.
pause
exit /b
#--EMBEDDED-POWERSHELL--#
$ErrorActionPreference = 'Stop'
$report = $env:DRIVER_AUDIT_REPORT
if ([string]::IsNullOrWhiteSpace($report)) { throw 'Report path not supplied.' }

function Read-WmiClass([string]$ClassName) {
    try {
        @(Get-CimInstance -ClassName $ClassName -ErrorAction Stop)
    } catch {
        @(Get-WmiObject -Class $ClassName -ErrorAction Stop)
    }
}
function Device-Name($Dev) {
    if ($Dev.Name) { return [string]$Dev.Name }
    if ($Dev.Caption) { return [string]$Dev.Caption }
    if ($Dev.Description) { return [string]$Dev.Description }
    return '(Unnamed device)'
}
function Hardware-Ids($Dev) {
    @(@($Dev.HardwareID) | Where-Object { $_ } | Select-Object -Unique -First 4)
}
function Context-Text($Dev) {
    (@((Device-Name $Dev),$Dev.PNPClass,$Dev.Service,$Dev.Manufacturer) + @($Dev.HardwareID) + @($Dev.CompatibleID)) -join ' '
}
function Classify($Dev) {
    $s = Context-Text $Dev
    $class = [string]$Dev.PNPClass
    # Match specific functions first; unknown PCI/ACPI devices are not assigned a guessed exact driver.
    if ($s -match '(?i)thunderbolt|usb4 host router') {
        return [pscustomobject]@{ Rank=2; Label='MEDIUM'; Area='Thunderbolt / USB4'; Why='Needed for compatible docks or high-speed external devices; not essential if unused.' }
    }
    if ($class -match '^(SCSIAdapter|HDC|DiskDrive|StorageController)$' -or $s -match 'PCI\\CC_01|VMD|Rapid Storage|NVMe|SATA|AHCI|RAID controller|mass storage') {
        return [pscustomobject]@{ Rank=4; Label='CRITICAL'; Area='Storage / controller'; Why='May affect drive access or stability. Use the correct storage driver; do not change BIOS VMD/AHCI settings.' }
    }
    if ($class -eq 'Display' -or $s -match 'PCI\\CC_03|GeForce|UHD Graphics|Iris Xe|VGA compatible|BasicDisplay') {
        return [pscustomobject]@{ Rank=3; Label='HIGH'; Area='Graphics'; Why='Affects display resolution, graphics acceleration and gaming. Intel integrated graphics plus NVIDIA RTX 3060 are expected on this Nitro 5.' }
    }
    if ($class -eq 'Bluetooth' -or $s -match 'Bluetooth|BTH\\|USB\\Class_E0&SubClass_01&Prot_01') {
        return [pscustomobject]@{ Rank=2; Label='MEDIUM'; Area='Bluetooth'; Why='Needed for wireless accessories, headphones and Bluetooth pairing.' }
    }
    if ($class -eq 'Net' -or $s -match 'PCI\\CC_02|network controller|ethernet controller|wireless LAN|Wi-Fi|WLAN') {
        return [pscustomobject]@{ Rank=3; Label='HIGH'; Area='Network'; Why='Needed for wired or wireless connectivity, updates and downloading other drivers.' }
    }
    if ($s -match 'precision touchpad|touch.?pad|ELAN|Synaptics|PNP0C50|ACPI\\VEN_SYNA|ACPI\\VEN_ELAN|I2C HID') {
        return [pscustomobject]@{ Rank=3; Label='HIGH'; Area='Touchpad / I2C input'; Why='Needed for built-in pointing and gestures; check Intel Serial IO first, then the correct touchpad driver.' }
    }
    if ($class -match '^(Keyboard|Mouse)$' -or $s -match 'keyboard controller|pointing device') {
        return [pscustomobject]@{ Rank=3; Label='HIGH'; Area='Keyboard / mouse'; Why='Affects basic laptop input.' }
    }
    if ($s -match 'PCI\\CC_0C03|USB host controller|USB xHCI') {
        return [pscustomobject]@{ Rank=3; Label='HIGH'; Area='USB controller'; Why='May affect USB ports and attached devices.' }
    }
    if ($s -match 'Gaussian|Neural Accelerator|Intel GNA') {
        return [pscustomobject]@{ Rank=1; Label='LOW'; Area='Intel GNA'; Why='Specialized low-power inference accelerator; usually optional for normal desktop use.' }
    }
    if ($s -match 'PCI\\CC_0C05|PCI\\CC_06|PCI\\CC_0780|chipset|SMBus|SM Bus|Management Engine|\bMEI\b|PCI Simple Communications Controller|Serial IO|Serial I/O|DPTF|Dynamic Platform|thermal framework|Dynamic Tuning|thermal subsystem|ACPI\\INT340|ACPI\\INTC10') {
        return [pscustomobject]@{ Rank=3; Label='HIGH'; Area='Chipset / platform / power'; Why='Important for hardware enumeration, platform services, thermal control or power management.' }
    }
    if ($class -eq 'Media' -or $class -eq 'AudioEndpoint' -or $s -match 'PCI\\CC_04|HDAUDIO\\|INTELAUDIO\\|Realtek.*Audio|Multimedia Audio|sound device|audio controller') {
        return [pscustomobject]@{ Rank=2; Label='MEDIUM'; Area='Audio'; Why='Affects speakers, microphone or audio over HDMI. Important for media but not usually for boot.' }
    }
    if ($class -match '^(Camera|Image)$' -or $s -match 'webcam|integrated camera|USB\\Class_0E') {
        return [pscustomobject]@{ Rank=2; Label='MEDIUM'; Area='Camera'; Why='Needed for video calls or webcam use.' }
    }
    if ($s -match 'card reader|memory card|SD host') {
        return [pscustomobject]@{ Rank=1; Label='LOW'; Area='Card reader'; Why='Useful only when using compatible memory cards.' }
    }
    if ($class -match '^(Printer|PrintQueue|WPD|Biometric|Sensor)$') {
        return [pscustomobject]@{ Rank=1; Label='LOW'; Area='Accessory / sensor'; Why='Usually not required for normal desktop operation; importance depends on use.' }
    }
    if ($class -eq 'System' -or $s -match '\bPCI\\VEN_|\bACPI\\') {
        return [pscustomobject]@{ Rank=3; Label='HIGH (review)'; Area='Unidentified platform device'; Why='Potential chipset, power, peripheral or controller device. Identify hardware IDs before installing anything.' }
    }
    return [pscustomobject]@{ Rank=0; Label='UNKNOWN'; Area='Unidentified device'; Why='Cannot safely infer function or importance from the reported data. Check hardware IDs.' }
}
function Problem-Description([int]$Code) {
    switch ($Code) {
        1  { 'Not configured correctly / installation required' }
        2  { 'Windows cannot load the driver' }
        3  { 'Possible driver corruption or resource issue' }
        10 { 'Device cannot start' }
        12 { 'Insufficient resources / conflict' }
        14 { 'Restart required' }
        18 { 'Driver reinstall required' }
        19 { 'Device configuration/registry problem' }
        21 { 'Device pending removal' }
        22 { 'Disabled (not evidence of a missing driver)' }
        24 { 'Not present, malfunctioning, or incomplete installation' }
        28 { 'DRIVER NOT INSTALLED (reported by Windows)' }
        29 { 'Disabled by firmware' }
        31 { 'Windows cannot load required drivers' }
        32 { 'Driver service disabled' }
        37 { 'Driver initialization failed' }
        39 { 'Driver could not be loaded' }
        41 { 'Driver loaded but hardware not found' }
        43 { 'Device reported a problem; Windows stopped it' }
        45 { 'Device not connected' }
        48 { 'Driver blocked due to compatibility' }
        52 { 'Windows cannot verify the driver signature' }
        default { 'Other Plug and Play device problem; investigate the code' }
    }
}
function Get-DriverDetail($Dev, $Lookup) {
    $id = [string]$Dev.PNPDeviceID
    if (-not $id) { $id=[string]$Dev.DeviceID }
    if ($id -and $Lookup.ContainsKey($id)) { return $Lookup[$id] }
    return $null
}
function Add-Line([string]$Line = '') {
    [void]$script:lines.Add($Line)
}
function Write-Entry($Entry) {
    Add-Line ('[{0}] {1} - {2}' -f $Entry.Priority.Label,$Entry.Kind,$Entry.Name)
    Add-Line ('  Function: {0}' -f $Entry.Priority.Area)
    Add-Line ('  Status:   {0}' -f $Entry.Status)
    Add-Line ('  Why:      {0}' -f $Entry.Priority.Why)
    $ids = @(Hardware-Ids $Entry.Device)
    if ($ids.Count) {
        Add-Line ('  Hardware IDs: {0}' -f ($ids -join '; '))
    } else {
        $compat = @(@($Entry.Device.CompatibleID) | Where-Object { $_ } | Select-Object -First 3)
        if ($compat.Count) { Add-Line ('  Compatible IDs: {0}' -f ($compat -join '; ')) }
        else { Add-Line '  Hardware IDs: not reported' }
    }
    if ($Entry.Driver) {
        Add-Line ('  Driver: {0} | version {1} | INF {2}' -f $Entry.Driver.DriverProviderName,$Entry.Driver.DriverVersion,$Entry.Driver.InfName)
    }
    Add-Line
}
$script:lines = New-Object 'System.Collections.Generic.List[string]'
Add-Line 'ACER NITRO AN515-57 - DRIVER HEALTH REPORT'
Add-Line ('Created: {0}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
Add-Line 'READ ONLY: this scan does not install, remove, update or enable drivers.'
Add-Line
try {
    $sys = @(Read-WmiClass Win32_ComputerSystem) | Select-Object -First 1
    $os = @(Read-WmiClass Win32_OperatingSystem) | Select-Object -First 1
    Add-Line ('Model: {0} {1}' -f $sys.Manufacturer,$sys.Model)
    Add-Line ('Windows: {0} | build {1} | {2}' -f $os.Caption,$os.BuildNumber,$os.OSArchitecture)
    if ($sys.Model -notmatch 'AN515-57') { Add-Line 'NOTE: reported model differs from AN515-57; priorities still work, but model-specific suggestions may not apply.' }
} catch {
    Add-Line 'Model / Windows details unavailable.'
}
Add-Line
try {
    $allDevices = @(Read-WmiClass Win32_PnPEntity)
} catch {
    Add-Line ('SCAN FAILED: Windows Plug and Play / WMI could not be queried: {0}' -f $_.Exception.Message)
    Add-Line 'A modified Windows build may have removed WMI components. No conclusion can be drawn from this failed scan.'
    $lines | Set-Content -LiteralPath $report -Encoding UTF8
    $lines | ForEach-Object { Write-Host $_ }
    exit 2
}
if ($allDevices.Count -eq 0) {
    Add-Line 'SCAN INCOMPLETE: WMI returned no devices. No conclusion can be drawn.'
    $lines | Set-Content -LiteralPath $report -Encoding UTF8
    $lines | ForEach-Object { Write-Host $_ }
    exit 2
}
$driverLookup = @{}
$driverInventoryOK = $true
try {
    foreach ($drv in @(Read-WmiClass Win32_PnPSignedDriver)) {
        if ($drv.DeviceID) { $driverLookup[[string]$drv.DeviceID] = $drv }
    }
    if ($driverLookup.Count -eq 0) { $driverInventoryOK = $false }
} catch { $driverInventoryOK = $false }
$devices = @($allDevices | Where-Object { $_.Present -ne $false -and $_.ConfigManagerErrorCode -ne 45 })
$missing = @()
$issues = @()
$disabled = @()
$generic = @()
$presentUnknown = 0
foreach ($d in $devices) {
    if ($null -eq $d.ConfigManagerErrorCode) { $presentUnknown++; continue }
    $code = [int]$d.ConfigManagerErrorCode
    $name = Device-Name $d
    $driver = Get-DriverDetail $d $driverLookup
    $priority = Classify $d
    if ($code -ne 0) {
        $kind = 'DEVICE PROBLEM'
        if ($code -eq 28) { $kind = 'MISSING DRIVER' }
        elseif ($code -eq 22) { $kind = 'DISABLED DEVICE' }
        elseif ($code -eq 1 -or $code -eq 18) { $kind = 'INSTALLATION / CONFIGURATION ISSUE' }
        $entry = [pscustomobject]@{ Priority=$priority; Kind=$kind; Name=$name; Status=('Code {0}: {1}' -f $code,(Problem-Description $code)); Device=$d; Driver=$driver }
        if ($code -eq 28) { $missing += $entry }
        elseif ($code -eq 22) { $disabled += $entry }
        else { $issues += $entry }
        continue
    }
    # Detect commonly functional fallback drivers; these are not Code 28 failures.
    $service = [string]$d.Service
    $ids = @($d.HardwareID) -join ' '
    if (($service -eq 'BasicDisplay' -or $name -match 'Microsoft Basic Display Adapter') -and ($d.PNPClass -eq 'Display' -or $ids -match 'PCI\\')) {
        $generic += [pscustomobject]@{ Priority=[pscustomobject]@{Rank=3;Label='HIGH';Area='Graphics';Why='Windows basic display fallback lacks full acceleration. Install Intel or NVIDIA model-specific graphics drivers.'}; Kind='GENERIC FALLBACK'; Name=$name; Status='Device working with basic graphics driver; OEM GPU driver recommended'; Device=$d; Driver=$driver }
    } elseif ($ids -match 'HDAUDIO\\FUNC_01&VEN_10EC' -and ($service -eq 'HdAudAddService' -or ($driver -and $driver.DriverProviderName -match 'Microsoft'))) {
        $generic += [pscustomobject]@{ Priority=[pscustomobject]@{Rank=2;Label='MEDIUM';Area='Realtek audio';Why='Generic audio can work but may lack Acer/Realtek enhancements, jack detection or vendor features.'};Kind='GENERIC FALLBACK'; Name=$name; Status='Microsoft generic Realtek-compatible audio; OEM audio driver may improve features'; Device=$d; Driver=$driver }
    }
}
Add-Line 'SUMMARY'
Add-Line ('Present or not-explicitly-disconnected devices checked: {0}' -f $devices.Count)
Add-Line ('Missing drivers (Code 28):                        {0}' -f $missing.Count)
Add-Line ('Other device problems:                            {0}' -f $issues.Count)
Add-Line ('Generic fallback drivers flagged:                 {0}' -f $generic.Count)
Add-Line ('Disabled devices (not necessarily missing):       {0}' -f $disabled.Count)
Add-Line ('Devices with unavailable problem code:            {0}' -f $presentUnknown)
if (-not $driverInventoryOK) { Add-Line 'WARNING: signed-driver inventory unavailable or empty; provider/version and fallback checks may be incomplete.' }
Add-Line
Add-Line 'PRIORITY LEGEND'
Add-Line '  CRITICAL = storage/controller access; review carefully, never force a storage driver.'
Add-Line '  HIGH     = core graphics, networking, input, chipset/platform or USB functions.'
Add-Line '  MEDIUM   = sound, Bluetooth, webcam and optional connectivity features.'
Add-Line '  LOW      = usually optional accessories or specialized features.'
Add-Line '  UNKNOWN  = function cannot be determined safely; inspect the hardware IDs.'
Add-Line 'Priority is estimated from Windows class, hardware ID and description. It is not a hardware diagnosis.'
Add-Line
Add-Line '1. MISSING DRIVERS (Windows Code 28)'
if ($missing.Count -eq 0) { Add-Line 'No Code 28 devices detected in this scan.'; Add-Line }
foreach ($entry in @($missing | Sort-Object @{Expression={$_.Priority.Rank};Descending=$true},Name)) { Write-Entry $entry }
Add-Line '2. OTHER DEVICE PROBLEMS (not all are missing drivers)'
if ($issues.Count -eq 0) { Add-Line 'No other problem codes detected.'; Add-Line }
foreach ($entry in @($issues | Sort-Object @{Expression={$_.Priority.Rank};Descending=$true},Name)) { Write-Entry $entry }
Add-Line '3. GENERIC FALLBACK DRIVER WARNINGS'
if ($generic.Count -eq 0) { Add-Line 'No selected generic fallback detected. Other generic Windows drivers may be perfectly normal.'; Add-Line }
foreach ($entry in @($generic | Sort-Object @{Expression={$_.Priority.Rank};Descending=$true},Name)) { Write-Entry $entry }
Add-Line '4. DISABLED DEVICES (informational)'
if ($disabled.Count -eq 0) { Add-Line 'No disabled devices detected.'; Add-Line }
foreach ($entry in @($disabled | Sort-Object Name)) { Write-Entry $entry }
Add-Line '5. NITRO 5 HARDWARE CHECKLIST (reported hardware, not proof of missing hardware)'
$groups = @(
    @{ Title='Integrated Intel GPU'; Test={ param($d) (([string]$d.PNPClass -eq 'Display') -or ((@($d.CompatibleID) -join ' ') -match 'PCI\\CC_03')) -and ((@($d.HardwareID) -join ' ') -match 'VEN_8086') } },
    @{ Title='NVIDIA dedicated GPU'; Test={ param($d) (([string]$d.PNPClass -eq 'Display') -or ((@($d.CompatibleID) -join ' ') -match 'PCI\\CC_03')) -and ((@($d.HardwareID) -join ' ') -match 'VEN_10DE') } },
    @{ Title='Physical network adapters'; Test={ param($d) (([string]$d.PNPClass -eq 'Net') -or ((@($d.CompatibleID) -join ' ') -match 'PCI\\CC_02')) -and ([string]$d.PNPDeviceID -match '^(PCI|USB)\\') } },
    @{ Title='Audio hardware'; Test={ param($d) (([string]$d.PNPClass -eq 'Media') -or ((Context-Text $d) -match 'HDAUDIO\\|INTELAUDIO\\|PCI\\CC_04')) -and ([string]$d.PNPDeviceID -match '^(PCI|HDAUDIO|INTELAUDIO|USB)\\') } },
    @{ Title='Bluetooth'; Test={ param($d) ([string]$d.PNPClass -eq 'Bluetooth' -and [string]$d.PNPDeviceID -match '^(USB|PCI)\\') -or ((Context-Text $d) -match 'USB\\Class_E0&SubClass_01&Prot_01') } },
    @{ Title='Touchpad / I2C HID'; Test={ param($d) (Context-Text $d) -match 'precision touchpad|touch.?pad|ELAN|Synaptics|PNP0C50|I2C HID' } },
    @{ Title='Chipset / Intel ME / thermal'; Test={ param($d) (Context-Text $d) -match 'SMBus|SM Bus|Management Engine|PCI Simple Communications Controller|Serial IO|Serial I/O|DPTF|Dynamic Platform|Dynamic Tuning|Intel.*Thermal' } }
)
foreach ($g in $groups) {
    Add-Line ('-- {0} --' -f $g.Title)
    $found = @($devices | Where-Object { & $g.Test $_ } | Sort-Object Name)
    if (-not $found.Count) { Add-Line '   Not identified by this scan; may be absent, hidden, unidentified, or working under another name.'; continue }
    foreach ($d in $found) {
        $drv = Get-DriverDetail $d $driverLookup
        $codeLabel = if ($null -eq $d.ConfigManagerErrorCode) { '?' } else { [string]$d.ConfigManagerErrorCode }
        $s = '   {0} | Code {1}' -f (Device-Name $d),$codeLabel
        if ($drv) { $s += (' | {0} | {1}' -f $drv.DriverProviderName,$drv.DriverVersion) }
        Add-Line $s
    }
}
Add-Line
Add-Line 'LIMITATIONS AND NEXT STEPS'
Add-Line '- Code 0 means no reported PnP problem; it does not prove a driver is optimal, current, or that all hardware is visible.'
Add-Line '- Missing apps such as NitroSense, Realtek Audio Console or NVIDIA Control Panel are not detected by this hardware scan.'
Add-Line '- Modified Windows 11 builds may remove services/WMI/Store components. A failed or partial scan is not proof of healthy drivers.'
Add-Line '- Match hardware IDs against official Acer AN515-57 drivers before choosing alternate hardware packages.'
Add-Line '- Normal report excludes full device instance identifiers and PC serial numbers; hardware IDs are included for identification.'
Add-Line '- Acer downloads: https://www.acer.com/pl-pl/support/product-support/AN515-57/downloads'
$lines | Set-Content -LiteralPath $report -Encoding UTF8
$lines | ForEach-Object { Write-Host $_ }
exit 0
