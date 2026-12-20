@echo off
setlocal EnableExtensions DisableDelayedExpansion
title AN515-57 - Windows 11 online driver setup
set "SELF=%~f0"
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -Command "$ErrorActionPreference='Stop'; $s=Get-Content -LiteralPath $env:SELF -Raw; $mark='#--ONLINE--#'; & ([scriptblock]::Create($s.Substring($s.LastIndexOf($mark)+$mark.Length)))"
set "RESULT=%ERRORLEVEL%"
pause
exit /b %RESULT%
#--ONLINE--#
$ErrorActionPreference='Stop'
$root=Split-Path -LiteralPath $env:SELF
$log=Join-Path $root 'install-session.log'
function Note([string]$message) {
    Write-Host $message
    Add-Content -LiteralPath $log -Value ("{0:s}  {1}" -f (Get-Date),$message) -Encoding UTF8
}
try {
    $principal=New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
    if (!$principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) { throw 'Right-click this BAT and select Run as administrator.' }
    $os=Get-CimInstance Win32_OperatingSystem
    $model=(Get-CimInstance Win32_ComputerSystem).Model
    if ($os.ProductType -ne 1 -or [int]$os.BuildNumber -lt 22000 -or $env:PROCESSOR_ARCHITECTURE -ne 'AMD64' -or $model -notmatch 'AN515-57(?![0-9])') {
        throw 'Requires Windows 11 x64 on an Acer AN515-57. Use 64-bit Windows PowerShell.'
    }
    $config=Get-Content -LiteralPath (Join-Path $root 'driver-manifest.json') -Raw | ConvertFrom-Json
    if ($config.criteria -ne "IsInstalled=0 and IsHidden=0 and Type='Driver'") { throw 'Unexpected search filter.' }
    $info=New-Object -ComObject Microsoft.Update.SystemInfo
    if ($info.RebootRequired) { throw 'Windows Update requires a restart. Restart and try again.' }
    Note "Scanning $model using the configured Windows Update service..."
    $session=New-Object -ComObject Microsoft.Update.Session
    $searcher=$session.CreateUpdateSearcher()
    $searcher.Online=$true
    $scan=$searcher.Search($config.criteria)
    if ($scan.ResultCode -ne 2) { throw "Incomplete search. Result code $($scan.ResultCode)." }
    $list=@()
    for ($i=0; $i -lt $scan.Updates.Count; $i++) {
        $u=$scan.Updates.Item($i)
        if (!$u.DriverClass -or "$($u.DriverClass) $($u.Title) $($u.DriverHardwareID)" -match 'firmware|BIOS|UEFI|system capsule' -or $u.InstallationBehavior.CanRequestUserInput) { continue }
        $list+=$u
        Note ("[{0}] {1}  ({2})" -f $list.Count,$u.Title,$u.DriverClass)
    }
    if (!$list.Count) { Note 'No eligible updates offered. Check the driver report and Acer support for missing devices.'; exit 0 }
    Write-Host 'Select only needed drivers. Avoid choosing multiple versions for one device.'
    Write-Host 'For NitroSense and other Acer utilities see DRIVER_LINKS.html.'
    $answer=Read-Host 'Enter numbers separated by commas, or press Enter to cancel'
    if ([string]::IsNullOrWhiteSpace($answer)) { exit 0 }
    if ($answer -notmatch '^\s*\d+(\s*,\s*\d+)*\s*$') { throw 'Invalid selection.' }
    $ids=@($answer.Split(',') | ForEach-Object { [int]$_ } | Select-Object -Unique)
    $updates=New-Object -ComObject Microsoft.Update.UpdateColl
    foreach ($id in $ids) {
        if ($id -lt 1 -or $id -gt $list.Count) { throw 'Selection out of range.' }
        $u=$list[$id-1]
        Write-Host $u.Title
        if (!$u.EulaAccepted) {
            Write-Host $u.EulaText
            if ((Read-Host 'Accept these terms? [y/N]') -ne 'y') { exit 0 }
            $u.AcceptEula()
        }
        [void]$updates.Add($u)
    }
    if ((Read-Host 'Connect AC power. Download and install the selection? [y/N]') -ne 'y') { exit 0 }
    $downloader=$session.CreateUpdateDownloader()
    $downloader.Updates=$updates
    Note 'Downloading selected drivers...'
    $download=$downloader.Download()
    if ($download.ResultCode -ne 2) { throw "Download incomplete (code $($download.ResultCode)). Installation cancelled." }
    $installer=$session.CreateUpdateInstaller()
    $installer.Updates=$updates
    if ($installer.IsBusy -or $installer.RebootRequiredBeforeInstallation) { throw 'Windows Update is busy or requires a restart.' }
    Note 'Installing drivers...'
    $result=$installer.Install()
    $failed=$result.ResultCode -ne 2
    for ($i=0; $i -lt $updates.Count; $i++) {
        $item=$result.GetUpdateResult($i)
        if ($item.ResultCode -ne 2) { $failed=$true }
        Note ("{0} | result {1} | HRESULT 0x{2:X8}" -f $updates.Item($i).Title,$item.ResultCode,$item.HResult)
    }
    if ($result.RebootRequired) { Note 'Restart required. Restart manually before checking devices.' }
    if ($failed) { throw 'Some updates failed. Review install-session.log and Windows Update history.' }
    Note 'Installation succeeded. Run the checker again after restarting.'
} catch {
    Write-Host $_.Exception.Message -ForegroundColor Red
    Add-Content -LiteralPath $log -Value $_.Exception.Message -Encoding UTF8 -ErrorAction SilentlyContinue
    exit 1
}
exit 0
