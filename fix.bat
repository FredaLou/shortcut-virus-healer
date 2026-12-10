@echo off
setlocal enabledelayedexpansion
color 0A
title Fix USB Drive and Virus Protection

:Start
cls
echo ===================================================
echo   Fix USB Drive and Virus Protection
echo ===================================================
echo.
echo Scanning available drives... Please wait.
echo.

set i=0
:: Get drives using PowerShell, excluding C:
for /f "skip=1 tokens=1,2,3 delims=|" %%A in ('powershell -NoProfile -Command "Get-CimInstance Win32_LogicalDisk | Where-Object { $_.DriveType -eq 2 -or $_.DriveType -eq 3 } | Where-Object { $_.DeviceID -ne 'C:' } | Select-Object DeviceID, VolumeName, @{Name='SizeGB';Expression={if($_.Size){[math]::Round($_.Size/1GB)}else{0}}} | ConvertTo-Csv -NoTypeInformation -Delimiter '|'"') do (
    set /a i+=1
    set "drive_!i!=%%~A"
    set "vname=%%~B"
    set "dsize=%%~C"
    if "!vname!"=="" set "vname=No_Name"
    echo   [!i!] Drive %%~A ^| Name: !vname! ^| Size: ~%%~C GB
)

echo.
if %i%==0 (
    echo ERROR: No drives found ^(excluding C:^).
    pause
    exit /b
)

set /p choice="Enter the number of the drive (e.g., 1) and press Enter: "
echo.

if not defined drive_%choice% (
    echo ERROR: Invalid choice. Press any key to try again...
    pause >nul
    goto Start
)

set "target_drive=!drive_%choice%!"
set "target_drive=!target_drive:~0,1!"
set "target_name=!vname!"
set "target_size=!dsize!"

echo ---------------------------------------------------
echo You have selected: Drive !target_drive!: (!target_name!)
echo Size: ~!target_size! GB
echo ---------------------------------------------------
set /p confirm="Are you SURE you want to process this drive? (Y/N): "
if /I not "%confirm%"=="Y" goto Start

echo.
echo Processing Drive !target_drive!:...
echo [1/3] Restoring hidden files...
attrib -h -r -s /s /d !target_drive!:\*.*
echo Done.

echo [2/3] Isolating virus shortcuts...
if not exist "!target_drive!:\_Virus_Shortcuts" (
    mkdir "!target_drive!:\_Virus_Shortcuts"
)
move "!target_drive!:\*.lnk" "!target_drive!:\_Virus_Shortcuts\" >nul 2>&1
echo Done.

echo [3/3] Creating and blocking autorun.inf...
if exist "!target_drive!:\autorun.inf" (
    attrib -h -r -s "!target_drive!:\autorun.inf"
    del /f /q "!target_drive!:\autorun.inf" >nul 2>&1
    rd /s /q "!target_drive!:\autorun.inf" >nul 2>&1
)
mkdir "!target_drive!:\autorun.inf" >nul 2>&1
attrib +h +s +r "!target_drive!:\autorun.inf"
echo Done.

echo.
echo ===================================================
echo SUCCESS - Drive !target_drive!: processed.
echo - Files restored.
echo - Shortcuts moved to "_Virus_Shortcuts" folder.
echo - Protection (autorun.inf) installed.
echo ===================================================
echo.

set /p again="Do you want to process another drive? (Y/N): "
if /I "%again%"=="Y" goto Start

echo Exiting... Goodbye!
timeout /t 2 >nul
exit /b