@echo off
setlocal EnableExtensions DisableDelayedExpansion
title Acer Nitro AN515-57 - Driver Setup
cd /d "%~dp0"
set "ROOT=%~dp0AN515-57_Windows10_x64_Drivers"
if exist "%~dp001_Core\" set "ROOT=%~dp0"
set "ARCH64=0"
if /i "%PROCESSOR_ARCHITECTURE%"=="AMD64" set "ARCH64=1"
if /i "%PROCESSOR_ARCHITEW6432%"=="AMD64" set "ARCH64=1"
if not "%ARCH64%"=="1" (
  echo This package needs 64-bit Windows on an Intel/AMD PC.
  pause
  exit /b 1
)
echo ==============================================================
echo Acer Nitro AN515-57 - official Windows 10 x64 drivers
echo Intel i5-11400H / NVIDIA RTX 3060 Laptop GPU
echo ==============================================================
echo Run on THIS model only. Connect AC power and back up your files.
echo This uses Acer's exact archived installers, not a generic updater.
echo.
echo 1. Download missing recommended packages, then launch installers.
echo 2. Launch recommended installers from downloaded ZIPs only.
echo 3. Download ALL 30 archives without installing anything.
echo 4. Exit
echo.
set "MODE="
set /p "MODE=Choose 1, 2, 3 or 4: "
if "%MODE%"=="4" exit /b 0
if "%MODE%"=="1" goto begin
if "%MODE%"=="2" goto begin
if "%MODE%"=="3" goto begin
echo Invalid selection.
pause
exit /b 1

:begin
set "OPTIONAL=N"
set "THUNDER=N"
set "RST=N"
if "%MODE%"=="3" goto prepare
echo.
echo Right-click this BAT and select Run as administrator for installation.
fltmc >nul 2>nul
if errorlevel 1 powershell.exe -NoProfile -Command "if (([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) { exit 0 } else { exit 1 }" >nul 2>nul
if errorlevel 1 (
  echo Administrator access could not be confirmed. Reopen this BAT as administrator.
  echo For downloading only, select option 3.
  pause
  exit /b 1
)
set /p "OPTIONAL=Include optional Acer/Killer/DTS/graphics consoles and Care Center? [y/N]: "
set /p "THUNDER=Include Thunderbolt drivers? Only if your model has Thunderbolt. [y/N]: "
set /p "RST=Include Intel RST/VMD storage driver? Only if your current controller uses it. [y/N]: "
echo.
echo When prompted by an installer, finish it and choose restart later if possible.
echo Both touchpad INFs will be offered to Windows Plug and Play. Windows chooses
echo the compatible driver; no force install or BIOS change is performed.
echo Older alternate Intel graphics and legacy GeForce Experience are not launched.
echo.
set "CONFIRM="
set /p "CONFIRM=Continue with this installation? [y/N]: "
if /i not "%CONFIRM%"=="Y" exit /b 0
:prepare
if not exist "%ROOT%" mkdir "%ROOT%"
if not exist "%ROOT%" (
  echo Cannot create driver folder.
  pause
  exit /b 1
)
set "LOG=%ROOT%\install-session.log"
>>"%LOG%" echo ==== %DATE% %TIME% mode %MODE% ====
set "FAILED=0"
set "PHASE=FETCH"
echo.
echo Checking and downloading archives...
call :iterate
if "%MODE%"=="3" goto finish
echo.
echo Starting the known Acer installers. Close each installer before proceeding.
set "PHASE=INSTALL"
call :iterate
goto finish

:iterate
REM Data is embedded below. Read via FOR rather than executing the data as commands.
for /f "tokens=2-8 delims=|" %%A in ('findstr /b /l /c:"::PKG|" "%~f0"') do (
  set "CATEGORY=%%A"
  set "KIND=%%B"
  set "GROUP=%%C"
  set "FILENAME=%%D"
  set "ENTRY=%%E"
  set "URL=%%F"
  set "HASH=%%G"
  call :process
)
exit /b 0

:process
if "%MODE%"=="3" goto chosen
if "%CATEGORY%"=="ALT" exit /b 0
if "%CATEGORY%"=="OPTIONAL" if /i not "%OPTIONAL%"=="Y" exit /b 0
if "%CATEGORY%"=="HW" if /i not "%THUNDER%"=="Y" exit /b 0
if "%CATEGORY%"=="RST" if /i not "%RST%"=="Y" exit /b 0
if "%CATEGORY%"=="HWAPP" if /i not "%THUNDER%"=="Y" exit /b 0
if "%CATEGORY%"=="HWAPP" if /i not "%OPTIONAL%"=="Y" exit /b 0
if "%CATEGORY%"=="RSTAPP" if /i not "%RST%"=="Y" exit /b 0
if "%CATEGORY%"=="RSTAPP" if /i not "%OPTIONAL%"=="Y" exit /b 0
:chosen
set "ARCHIVE=%ROOT%\%GROUP%\%FILENAME%"
if not exist "%ROOT%\%GROUP%" mkdir "%ROOT%\%GROUP%"
if not exist "%ARCHIVE%" if exist "%~dp0%FILENAME%" set "ARCHIVE=%~dp0%FILENAME%"
if not exist "%ARCHIVE%" if exist "%ROOT%\%FILENAME%" set "ARCHIVE=%ROOT%\%FILENAME%"
if "%PHASE%"=="INSTALL" goto install
if exist "%ARCHIVE%" (
  echo Checking %FILENAME%
  call :verify
  if not errorlevel 1 exit /b 0
  echo Archive failed its SHA-256 check. Remove or replace it manually.
  goto fail
)
if "%MODE%"=="2" (
  echo Missing: %FILENAME%
  goto fail
)
echo Downloading %FILENAME%
where curl.exe >nul 2>nul
if errorlevel 1 goto usepowershell
curl.exe --fail --location --retry 2 --connect-timeout 25 --output "%ARCHIVE%.part" "%URL%"
if errorlevel 1 goto fail
goto downloaded
:usepowershell
where powershell.exe >nul 2>nul
if errorlevel 1 (
  echo Neither curl.exe nor PowerShell is available. Download manually:
  echo "%URL%"
  goto fail
)
powershell.exe -NoProfile -Command "$ErrorActionPreference='Stop'; [Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12; Invoke-WebRequest -UseBasicParsing -Uri $env:URL -OutFile ($env:ARCHIVE+'.part')"
if errorlevel 1 goto fail
:downloaded
move /y "%ARCHIVE%.part" "%ARCHIVE%" >nul
if errorlevel 1 goto fail
call :verify
if errorlevel 1 (
  echo Download failed SHA-256 verification. Do not execute it.
  goto fail
)
echo Verified: %FILENAME%
exit /b 0

:install
if not exist "%ARCHIVE%" goto fail
call :verify
if errorlevel 1 goto fail
set "DEST=%ROOT%\Extracted\%FILENAME:~0,-4%"
set "EXEC=%DEST%\%ENTRY%"
if exist "%DEST%" (
  echo Existing extracted folder will be refreshed from the verified ZIP.
  REM Keep user data safe: do not automatically delete files or old extracted folders.
  set "DEST=%ROOT%\Extracted\%FILENAME:~0,-4%_fresh_%RANDOM%%RANDOM%"
)
set "EXEC=%DEST%\%ENTRY%"
mkdir "%DEST%" 2>nul
if errorlevel 1 goto fail
echo Extracting %FILENAME%
where powershell.exe >nul 2>nul
if errorlevel 1 goto use_tar
powershell.exe -NoProfile -Command "$ErrorActionPreference='Stop'; Expand-Archive -LiteralPath $env:ARCHIVE -DestinationPath $env:DEST -Force"
if not errorlevel 1 goto extracted
echo PowerShell extraction failed. Trying tar if available.
:use_tar
where tar.exe >nul 2>nul
if errorlevel 1 (
  echo No working ZIP extractor. Extract the archive manually.
  goto fail
)
tar.exe -xf "%ARCHIVE%" -C "%DEST%"
if errorlevel 1 goto fail
:extracted
if not exist "%EXEC%" (
  echo Expected installer missing: "%EXEC%"
  goto fail
)
echo.
echo Launching %FILENAME%
for %%F in ("%EXEC%") do pushd "%%~dpF"
if errorlevel 1 goto fail
if "%KIND%"=="CMD" goto launch_cmd
if "%KIND%"=="INF" goto launch_inf
start "" /wait "%EXEC%"
set "RC=%ERRORLEVEL%"
goto returned
:launch_cmd
REM Run Acer's own command in a child CMD so EXIT in the script cannot end this launcher.
start "" /wait cmd.exe /d /c call "%EXEC%"
set "RC=%ERRORLEVEL%"
goto returned
:launch_inf
pnputil.exe /add-driver "%EXEC%" /install
set "RC=%ERRORLEVEL%"
:returned
popd
>>"%LOG%" echo %FILENAME% installer returned %RC%
if "%RC%"=="0" exit /b 0
if "%RC%"=="3010" (
  echo Restart requested. Complete remaining packages before restarting.
  exit /b 0
)
if "%RC%"=="1641" (
  echo Installer requested an immediate restart.
  exit /b 0
)
echo Installer returned %RC%. Review the message above; continuing with remaining packages.
set /a FAILED+=1 >nul
exit /b 0

:verify
REM SHA-256 is from the exact Acer archive downloaded and checked during preparation.
REM No archive is launched when its hash cannot be verified.
where powershell.exe >nul 2>nul
if errorlevel 1 goto verify_certutil
powershell.exe -NoProfile -Command "$ErrorActionPreference='Stop'; if ((Get-FileHash -LiteralPath $env:ARCHIVE -Algorithm SHA256).Hash -ne $env:HASH) { exit 1 }; exit 0" >nul 2>nul
if not errorlevel 1 exit /b 0
:verify_certutil
where certutil.exe >nul 2>nul
if errorlevel 1 exit /b 1
certutil.exe -hashfile "%ARCHIVE%" SHA256 | findstr /i /l /c:"%HASH%" >nul
exit /b %ERRORLEVEL%

:fail
echo FAILED OR MISSING: %FILENAME%
>>"%LOG%" echo FAILED OR MISSING: %FILENAME%
set /a FAILED+=1 >nul
exit /b 0

:finish
echo.
echo Driver folder: "%ROOT%"
echo Log: "%LOG%"
echo Failures or missing packages: %FAILED%
if "%MODE%"=="3" (
  echo Download-only mode complete. Run again and select option 2 to install.
) else (
  echo Installation launches complete. Installer return codes do not prove
  echo every device is installed. Restart manually, then check Device Manager.
)
echo Tiny10 may lack services, Store/AppX components or runtimes required by utilities.
pause
if "%FAILED%"=="0" exit /b 0
exit /b 1

REM Package data: category, method, folder, archive, exact launch path, official URL, SHA256.
::PKG|CORE|EXE|01_Core|Chipset_intel_10.1.34.8_W10x64_A.zip|Chipset_intel_10.1.34.8_W10x64\SetupChipset.exe|https://global-download.acer.com/GDFiles/Driver/Chipset/Chipset_intel_10.1.34.8_W10x64_A.zip?acerid=637558935044634833&Step1=&Step2=&Step3=NITRO%20AN515-57&OS=ALL&LC=pl&BC=ACER&SC=EMEA_20|bd105b9eb614cc8d77402baf4b4b0ebfbf8d63b868bdbe492b278f7a8250d5e6
::PKG|CORE|EXE|07_Other_Hardware|Turbo Boost_Intel_2108.100.0.1053_W10x64_A.zip|Turbo Boost_Intel_2108.100.0.1053_W10x64\SetupME.exe|https://global-download.acer.com/GDFiles/Driver/Turbo%20Boost/Turbo%20Boost_Intel_2108.100.0.1053_W10x64_A.zip?acerid=637558967503627803&Step1=&Step2=&Step3=NITRO%20AN515-57&OS=ALL&LC=pl&BC=ACER&SC=EMEA_20|e61bdfc58887032761af79aa6ba7a411bd5cec1f3198fed510f308dc6353b168
::PKG|CORE|CMD|01_Core|IO Drivers_Intel_30.100.2042.1_W10x64_A.zip|IO Drivers_Intel_30.100.2042.1_W10x64\Setup_Driver.cmd|https://global-download.acer.com/GDFiles/Driver/IO%20Drivers/IO%20Drivers_Intel_30.100.2042.1_W10x64_A.zip?acerid=637558915649120423&Step1=&Step2=&Step3=NITRO%20AN515-57&OS=ALL&LC=pl&BC=ACER&SC=EMEA_20|48f120d16cc5f85867ce164e76763b1c73de6111d3376c2efa82589ed2fff72f
::PKG|CORE|CMD|01_Core|DPTF_Intel_8.7.10402.18389_W10x64_A.zip|DPTF_Intel_8.7.10402.18389_W10x64\Setup_Driver.cmd|https://global-download.acer.com/GDFiles/Driver/DPTF/DPTF_Intel_8.7.10402.18389_W10x64_A.zip?acerid=637558902496345400&Step1=&Step2=&Step3=NITRO%20AN515-57&OS=ALL&LC=pl&BC=ACER&SC=EMEA_20|8b362e5d4377f122cf25f716ab2630bf19364a423f1483c7da278a945e065d76
::PKG|CORE|CMD|01_Core|Intel GNA_Intel_2.00.00.1097_W10x64_A.zip|Intel GNA_Intel_2.00.00.1097_W10x64\Setup_Driver.cmd|https://global-download.acer.com/GDFiles/Driver/Intel%20GNA/Intel%20GNA_Intel_2.00.00.1097_W10x64_A.zip?acerid=637558919545733986&Step1=&Step2=&Step3=NITRO%20AN515-57&OS=ALL&LC=pl&BC=ACER&SC=EMEA_20|247f050f9976dcd8430f712fbc9f6791fe3373b1fe13aa1a7956b315e365c5ea
::PKG|CORE|EXE|02_Network|LAN_Killer_10.47.121.2021_W10x64_A.zip|LAN_Killer_10.47.121.2021_W10x64\Setup.exe|https://global-download.acer.com/GDFiles/Driver/Lan/LAN_Killer_10.47.121.2021_W10x64_A.zip?acerid=637558934231078045&Step1=&Step2=&Step3=NITRO%20AN515-57&OS=ALL&LC=pl&BC=ACER&SC=EMEA_20|27390f787f3b321b8bd1bc65e7b6c519eb38e26ca782efd26152b6f4d3c734df
::PKG|CORE|EXE|02_Network|Wireless LAN_Killer_22.40.0.7_W10x64_A.zip|Wireless LAN_Killer_22.40.0.7_W10x64\Setup.exe|https://global-download.acer.com/GDFiles/Driver/Wireless%20LAN/Wireless%20LAN_Killer_22.40.0.7_W10x64_A.zip?acerid=637558969135279295&Step1=&Step2=&Step3=NITRO%20AN515-57&OS=ALL&LC=pl&BC=ACER&SC=EMEA_20|1979d2bb29251c701b1e2cbe76a6c2ae3a93e823031e6193d43aa0a6f5c1a861
::PKG|CORE|CMD|02_Network|Bluetooth_Killer_22.40.0.2_W10x64_A.zip|Bluetooth_Killer_22.40.0.2_W10x64\Setup_Driver.cmd|https://global-download.acer.com/GDFiles/Driver/Bluetooth/Bluetooth_Killer_22.40.0.2_W10x64_A.zip?acerid=637558901550335376&Step1=&Step2=&Step3=NITRO%20AN515-57&OS=ALL&LC=pl&BC=ACER&SC=EMEA_20|7f580964a167b1c2cd8713e4aecd654c69d478aea3e3cd4f1eb76f705ce1513e
::PKG|CORE|CMD|04_Input|Airplane Mode_Acer_1.0.0.5_W10x64_A.zip|Airplane Mode_Acer_1.0.0.5_W10x64\Setup_Driver.cmd|https://global-download.acer.com/GDFiles/Driver/Airplane%20Mode/Airplane%20Mode_Acer_1.0.0.5_W10x64_A.zip?acerid=637558874265000647&Step1=&Step2=&Step3=NITRO%20AN515-57&OS=ALL&LC=pl&BC=ACER&SC=EMEA_20|4e329f3cd44cb007c9152f7eeb702aff9545a89accb1be291ffdc1bdc5bb6781
::PKG|CORE|INF|04_Input|TouchPad_ELANTECH_13.6.19.2_W10x64_A.zip|TouchPad_ELANTECH_13.6.19.2_W10x64\ETDI2C.inf|https://global-download.acer.com/GDFiles/Driver/TouchPad/TouchPad_ELANTECH_13.6.19.2_W10x64_A.zip?acerid=637558951560404316&Step1=&Step2=&Step3=NITRO%20AN515-57&OS=ALL&LC=pl&BC=ACER&SC=EMEA_20|9764d48f9e14d604d4356024140c84b1372472af0f4d41dc05cb9dcf0f593287
::PKG|CORE|INF|04_Input|TouchPad_Synaptics_19.0.25.10_W10x64_A.zip|TouchPad_Synaptics_19.0.25.10_W10x64\SynRMIHID.inf|https://global-download.acer.com/GDFiles/Driver/TouchPad/TouchPad_Synaptics_19.0.25.10_W10x64_A.zip?acerid=637558951779723483&Step1=&Step2=&Step3=NITRO%20AN515-57&OS=ALL&LC=pl&BC=ACER&SC=EMEA_20|1f5d87b3c10714e8784bd66b9f98bc7847d42f31cb64419d206f665d1fad504c
::PKG|CORE|EXE|05_Graphics|VGA_Intel_27.20.100.9565_W10x64_A.zip|Installer.exe|https://global-download.acer.com/GDFiles/Driver/VGA/VGA_Intel_27.20.100.9565_W10x64_A.zip?acerid=637647872084808385&Step1=&Step2=&Step3=NITRO%20AN515-57&OS=ALL&LC=pl&BC=ACER&SC=EMEA_20|b50a973ffed9652b4acb0e43c90231f86d855ea1082e4930c29fc2ab69c3b8b2
::PKG|CORE|EXE|05_Graphics|VGA_NVIDIA_27.21.14.6179_W10x64_A.zip|VGA_NVIDIA_27.21.14.6179_W10x64_(RTX 3060)\setup.exe|https://global-download.acer.com/GDFiles/Driver/VGA/VGA_NVIDIA_27.21.14.6179_W10x64_A.zip?acerid=637601208769441702&Step1=&Step2=&Step3=NITRO%20AN515-57&OS=ALL&LC=pl&BC=ACER&SC=EMEA_20|e6845d79b144272936fb59b12d6074e926b6e3c1705f32a19d5254df8f3f5a01
::PKG|CORE|EXE|06_Audio|Audio_Realtek_6.0.9132.1_W10x64_A.zip|Audio_Realtek_6.0.9132.1_W10x64\Setup.exe|https://global-download.acer.com/GDFiles/Driver/Audio/Audio_Realtek_6.0.9132.1_W10x64_A.zip?acerid=637558898932183928&Step1=&Step2=&Step3=NITRO%20AN515-57&OS=ALL&LC=pl&BC=ACER&SC=EMEA_20|5e8cfca7226fd73ea0272d98df49e07a26b3a65fd0e569b72f48a2e22dbe964a
::PKG|HW|CMD|07_Other_Hardware|Thunderbolt_Intel_1.41.1094.0_W10x64_A.zip|Thunderbolt_Intel_1.41.1094.0_W10x64\Setup_Driver.cmd|https://global-download.acer.com/GDFiles/Driver/Thunderbolt/Thunderbolt_Intel_1.41.1094.0_W10x64_A.zip?acerid=637558950239661786&Step1=&Step2=&Step3=NITRO%20AN515-57&OS=ALL&LC=pl&BC=ACER&SC=EMEA_20|e2ac9c309886966ca479acaf0e8da2cbcdd906a289a41e2df6357d646a7af9c2
::PKG|RST|INF|03_Storage|IRST_Intel_18.3.0.1003_W10x64_A.zip|IRST_Intel_18.3.0.1003_W10x64\iaStorVD.inf|https://global-download.acer.com/GDFiles/Driver/IRST/IRST_Intel_18.3.0.1003_W10x64_A.zip?acerid=638058212164835695&Step1=&Step2=&Step3=NITRO%20AN515-57&OS=ALL&LC=pl&BC=ACER&SC=EMEA_20|3bd159ede2f501fcbdb86c3be7fd2a70224b7560aa4e08c48980423526af336d
::PKG|CORE|EXE|09_Acer_Apps|Nitro Sense_Acer_3.01.3056_W10x64_A.zip|NitroSense_V3.01.3056_MSFT_SIGNED_20260424\Setup.exe|https://global-download.acer.com/GDFiles/Application/Nitro%20Sense/Nitro%20Sense_Acer_3.01.3056_W10x64_A.zip?acerid=639143385904591528&Step1=&Step2=&Step3=NITRO%20AN515-57&OS=ALL&LC=pl&BC=ACER&SC=EMEA_20|f9185452fd6baf23ac33f417a35f98686e202e10f1bd1745908e5bfcab971622
::PKG|CORE|EXE|09_Acer_Apps|Quick Access_Acer_3.00.3038_W10x64_A.zip|QuickAccess_Acer_3.00.3038_W10x64\Setup.exe|https://global-download.acer.com/GDFiles/Application/Quick%20Access/Quick%20Access_Acer_3.00.3038_W10x64_A.zip?acerid=637788500082979081&Step1=&Step2=&Step3=NITRO%20AN515-57&OS=ALL&LC=pl&BC=ACER&SC=EMEA_20|8a72bdf47c05b285759a941c8b9e81da5aae1423bada292c0c968ae01421c64a
::PKG|OPTIONAL|EXE|09_Acer_Apps|Acer Care Center_Acer_4.00.3060_W10x64_A.zip|Acer Care Center_v4.00.3060 MSFT SIGNED_20260510\Setup.exe|https://global-download.acer.com/GDFiles/Application/Acer%20Care%20Center/Acer%20Care%20Center_Acer_4.00.3060_W10x64_A.zip?acerid=639160652761275099&Step1=&Step2=&Step3=NITRO%20AN515-57&OS=ALL&LC=pl&BC=ACER&SC=EMEA_20|b17aacb2c9fdf2373cf29b2c746d39410e4c7d8ff4753ea84c876961e07eac9d
::PKG|RSTAPP|CMD|08_Optional_Utilities|IRST Utility_Intel_18.1.1014.0_W10x64_A.zip|IRST Utility_Intel_18.1.1014.0_W10x64\Setup_APP.cmd|https://global-download.acer.com/GDFiles/Driver/IRST%20Utility/IRST%20Utility_Intel_18.1.1014.0_W10x64_A.zip?acerid=637558920934950179&Step1=&Step2=&Step3=NITRO%20AN515-57&OS=ALL&LC=pl&BC=ACER&SC=EMEA_20|024de5cfced6004e860abd52d899817a98763e69c3c53034dc7eb8d07bfab500
::PKG|HWAPP|CMD|08_Optional_Utilities|Thunderbolt Utility_Intel_1.0.30.0_W10x64_A.zip|Thunderbolt Utility_Intel_1.0.30.0_W10x64\Setup_APP.cmd|https://global-download.acer.com/GDFiles/Driver/Thunderbolt%20Utility/Thunderbolt%20Utility_Intel_1.0.30.0_W10x64_A.zip?acerid=637558951062356178&Step1=&Step2=&Step3=NITRO%20AN515-57&OS=ALL&LC=pl&BC=ACER&SC=EMEA_20|3d51204a84db4e1eb1eafda2ca306a162ccbdc951ffb420b6b4ee60bb277bfbe
::PKG|OPTIONAL|EXE|08_Optional_Utilities|Wireless LAN_Killer_2.3.1513_W10x64_A.zip|Wireless LAN_Killer_2.3.1513_W10x64_(Killer Suite)\Setup.exe|https://global-download.acer.com/GDFiles/Driver/Wireless%20LAN/Wireless%20LAN_Killer_2.3.1513_W10x64_A.zip?acerid=637558933063227445&Step1=&Step2=&Step3=NITRO%20AN515-57&OS=ALL&LC=pl&BC=ACER&SC=EMEA_20|8006348cd65f1fbd4b49e174a5d3e50787e699681fcb70060b40ae6506583ac9
::PKG|OPTIONAL|CMD|08_Optional_Utilities|Wireless LAN_Killer_2.2.3314.0_W10x64_A.zip|Wireless LAN_Killer_2.2.3314.0_W10x64_(Killer control center)\Setup_APP.cmd|https://global-download.acer.com/GDFiles/Driver/Wireless%20LAN/Wireless%20LAN_Killer_2.2.3314.0_W10x64_A.zip?acerid=637558971295779649&Step1=&Step2=&Step3=NITRO%20AN515-57&OS=ALL&LC=pl&BC=ACER&SC=EMEA_20|9abf70d8a64d0447fd15cd5a79f712dc8f5019491b88948ea90c80165141868e
::PKG|OPTIONAL|CMD|08_Optional_Utilities|Audio Console_Realtek_1.20.238.0_W10x64_A.zip|Audio Console_Realtek_1.20.238.0_W10x64\Setup_APP.cmd|https://global-download.acer.com/GDFiles/Driver/Audio%20Console/Audio%20Console_Realtek_1.20.238.0_W10x64_A.zip?acerid=637558899745359609&Step1=&Step2=&Step3=NITRO%20AN515-57&OS=ALL&LC=pl&BC=ACER&SC=EMEA_20|59ea14038cf95a6c38f5183105736d25b9877e886327d11ad71bf1b5c1871ab4
::PKG|OPTIONAL|CMD|08_Optional_Utilities|VGA Utility_Intel_1.100.3282.0_W10x64_A.zip|VGA Utility_Intel_1.100.3282.0_W10x64\Setup_APP.cmd|https://global-download.acer.com/GDFiles/Driver/VGA%20Utility/VGA%20Utility_Intel_1.100.3282.0_W10x64_A.zip?acerid=637558918878296771&Step1=&Step2=&Step3=NITRO%20AN515-57&OS=ALL&LC=pl&BC=ACER&SC=EMEA_20|1f97a15b7efc03154716993a6844499d4a19511b35975215ee791545302f2102
::PKG|OPTIONAL|CMD|08_Optional_Utilities|VGA Utility_NVIDIA_8.1.958.0_W10x64_A.zip|VGA Utility_NVIDIA_8.1.958.0_W10x64\Setup_APP.cmd|https://global-download.acer.com/GDFiles/Driver/VGA%20Utility/VGA%20Utility_NVIDIA_8.1.958.0_W10x64_A.zip?acerid=637558949490200564&Step1=&Step2=&Step3=NITRO%20AN515-57&OS=ALL&LC=pl&BC=ACER&SC=EMEA_20|1751b7890969f6a63b596447322bd0a3f1bb2c41666d5408f812e70f21981a0d
::PKG|OPTIONAL|CMD|08_Optional_Utilities|XPERI DTS Utility_XPERI_1.10.1.0_W10x64_A.zip|XPERI DTS Utility_XPERI_1.10.1.0_W10x64_(DTS Console)\Setup_APP.cmd|https://global-download.acer.com/GDFiles/Driver/XPERI%20DTS%20Utility/XPERI%20DTS%20Utility_XPERI_1.10.1.0_W10x64_A.zip?acerid=637558905843873593&Step1=&Step2=&Step3=NITRO%20AN515-57&OS=ALL&LC=pl&BC=ACER&SC=EMEA_20|d9787565032e5a367238b2eaa52cb4a4a95aba831799ef204c44052497c481b1
::PKG|OPTIONAL|CMD|08_Optional_Utilities|XPERI DTS Utility_XPERI_2020.4.45.0_W10x64_A.zip|XPERI DTS Utility_XPERI_2020.4.45.0_W10x64_(DTS sound)\Setup_APP.cmd|https://global-download.acer.com/GDFiles/Driver/XPERI%20DTS%20Utility/XPERI%20DTS%20Utility_XPERI_2020.4.45.0_W10x64_A.zip?acerid=637558914977251053&Step1=&Step2=&Step3=NITRO%20AN515-57&OS=ALL&LC=pl&BC=ACER&SC=EMEA_20|4f2eb2479d7c76d482efc8ecd3712115c5e101501ff21e71cd1cfecd470f4be3
::PKG|ALT|EXE|08_Optional_Utilities|VGA_NVIDIA_3.21.0.36_W10x64_A.zip|VGA_NVIDIA_3.21.0.36_W10x64_(GeForce Experience)\setup.exe|https://global-download.acer.com/GDFiles/Driver/VGA/VGA_NVIDIA_3.21.0.36_W10x64_A.zip?acerid=637558941648400997&Step1=&Step2=&Step3=NITRO%20AN515-57&OS=ALL&LC=pl&BC=ACER&SC=EMEA_20|5eab3f7a4880a36f5fa8c2efc1c921178cab31b0e63ba821cf85f9c05056115e
::PKG|ALT|EXE|10_Alternate|VGA_Intel_27.20.100.9365_W10x64_A.zip|VGA_Intel_27.20.100.9365_W10x64_(UMA)\igxpin.exe|https://global-download.acer.com/GDFiles/Driver/VGA/VGA_Intel_27.20.100.9365_W10x64_A.zip?acerid=637558931461907049&Step1=&Step2=&Step3=NITRO%20AN515-57&OS=ALL&LC=pl&BC=ACER&SC=EMEA_20|1fa9151eeb6c35ede61d5b283e3c0521f9af23d689c1fd7f69bec41491380720
