@echo off
setlocal EnableExtensions DisableDelayedExpansion
title USB Drive Tool

rem ==============================================================
rem  USB DRIVE TOOL - DiskPart menu for Windows 8 / 10 / 11
rem
rem  - Only disks that Windows reports as USB can be selected.
rem  - Boot and system disks are always refused.
rem  - Erasing needs the word ERASE typed in full.
rem ==============================================================


rem ==============================================================
rem  STARTUP
rem ==============================================================

fltmc >nul 2>&1
if not errorlevel 1 goto START
echo.
echo   Requesting administrator rights...
set "SELF=%~f0"
powershell -NoProfile -Command "Start-Process -FilePath $env:SELF -Verb RunAs"
exit /b

:START
set "DPS=%TEMP%\usbtool_%RANDOM%%RANDOM%.txt"
set "POLICY=HKLM\SYSTEM\CurrentControlSet\Control\StorageDevicePolicies"
set "DISK="
set "SIG="


rem ==============================================================
rem  DRIVE SELECTION
rem ==============================================================

:SELECT
color 0B
cls
echo.
echo  ==============================================================
echo                       SELECT A USB DRIVE
echo  ==============================================================
powershell -NoProfile -Command "$d=@(Get-Disk | Where-Object {$_.BusType -eq 'USB' -and -not $_.IsBoot -and -not $_.IsSystem}); if($d.Count){$d | Sort-Object Number | Format-Table Number,FriendlyName,@{n='Size(GB)';e={[math]::Round($_.Size/1GB,1)}},@{n='Letter';e={(Get-Partition -DiskNumber $_.Number -ErrorAction SilentlyContinue | Where-Object {[int]$_.DriveLetter -gt 0} | ForEach-Object {$_.DriveLetter}) -join ' '}},IsReadOnly -AutoSize}else{Write-Host; Write-Host '  No USB drive found. Plug one in and press R.'; Write-Host}"
echo  --------------------------------------------------------------
echo   R = Refresh list     Q = Quit
echo  --------------------------------------------------------------
set "DISK="
set "SIG="
set "REPLY="
set /p "REPLY=  Disk number: "
if not defined REPLY goto SELECT
set "REPLY=%REPLY:"=%"
if not defined REPLY goto SELECT
if /i "%REPLY%"=="Q" goto END
if /i "%REPLY%"=="R" goto SELECT
set "BAD="
for /f "delims=0123456789" %%A in ("%REPLY%") do set "BAD=1"
if defined BAD goto BADDISK
set "DISK=%REPLY%"
call :LOAD
if not defined I_SIG goto BADDISK
set "SIG=%I_SIG%"
goto SHOWMENU

:BADDISK
echo.
echo   [!] Not a selectable USB disk. Use a number from the list.
echo.
pause
goto SELECT


rem ==============================================================
rem  MAIN MENU
rem ==============================================================

:MENU
call :VERIFY
if errorlevel 1 goto SELECT

:SHOWMENU
color 0B
cls
echo.
echo  ==============================================================
echo                         USB DRIVE TOOL
echo  ==============================================================
echo   Drive        : Disk %DISK% - %SIG%
echo   Letter       : %I_LTR%
echo   Name         : %I_LABEL%
echo   File system  : %I_FS%   [%I_STYLE%]
echo   Free space   : %I_FREE%
echo   Health       : %I_HEALTH%
echo   Read-only    : %I_RO%
echo   PC-wide lock : %I_PC%
echo  --------------------------------------------------------------
echo   PROTECT
echo     [1] Set read-only
echo     [2] Clear read-only
echo     [7] PC-wide USB write protection ON
echo     [8] PC-wide USB write protection OFF
echo.
echo   ERASE - deletes everything on the drive
echo     [4] Clean disk         quick, removes partitions
echo     [5] Clean all          overwrites every sector, slow
echo     [6] Clean and format   makes the drive usable again
echo.
echo   MANAGE
echo     [3] Disk details       [C] Check and repair errors
echo     [N] Rename drive       [L] Change drive letter
echo     [E] Safely eject
echo.
echo     [R] Refresh   [9] Choose another drive   [0] Exit
echo  ==============================================================
choice /c 1234567890CNLER /n /m "  Choose an option: "
goto OPT_%ERRORLEVEL%

:OPT_0
goto END
:OPT_1
goto RO_SET
:OPT_2
goto RO_CLEAR
:OPT_3
goto DETAILS
:OPT_4
goto CLEAN
:OPT_5
goto CLEANALL
:OPT_6
goto FORMAT
:OPT_7
goto PC_ON
:OPT_8
goto PC_OFF
:OPT_9
goto SELECT
:OPT_10
goto END
:OPT_11
goto CHECK
:OPT_12
goto RENAME
:OPT_13
goto LETTER
:OPT_14
goto EJECT
:OPT_15
goto MENU
:OPT_255
goto END


rem ==============================================================
rem  PROTECT
rem ==============================================================

:RO_SET
call :HEADER "SET READ-ONLY"
call :VERIFY
if errorlevel 1 goto SELECT
>"%DPS%" echo select disk %DISK%
>>"%DPS%" echo attributes disk set readonly
>>"%DPS%" echo attributes disk
call :RUN
goto BACK

:RO_CLEAR
call :HEADER "CLEAR READ-ONLY"
call :VERIFY
if errorlevel 1 goto SELECT
>"%DPS%" echo select disk %DISK%
>>"%DPS%" echo attributes disk clear readonly
>>"%DPS%" echo attributes disk
call :RUN
goto BACK

:PC_ON
call :HEADER "PC-WIDE USB WRITE PROTECTION: ON"
reg add "%POLICY%" /v WriteProtect /t REG_DWORD /d 1 /f >nul
if errorlevel 1 goto REGFAIL
echo   [OK] Protection is ON for every USB drive on this PC.
echo        Unplug and reconnect USB drives to apply it.
goto BACK

:PC_OFF
call :HEADER "PC-WIDE USB WRITE PROTECTION: OFF"
reg add "%POLICY%" /v WriteProtect /t REG_DWORD /d 0 /f >nul
if errorlevel 1 goto REGFAIL
echo   [OK] Protection is OFF for this PC.
echo        Unplug and reconnect USB drives to apply it.
goto BACK

:REGFAIL
echo   [FAILED] The setting could not be changed.
goto BACK


rem ==============================================================
rem  ERASE
rem ==============================================================

:CLEAN
call :HEADER "CLEAN DISK"
call :CONFIRM
if errorlevel 2 goto SELECT
if errorlevel 1 goto BACK
>"%DPS%" echo select disk %DISK%
>>"%DPS%" echo attributes disk clear readonly
>>"%DPS%" echo clean
call :RUN
if errorlevel 1 goto BACK
echo        The drive is empty now. Use option 6 to make it usable.
goto BACK

:CLEANALL
call :HEADER "CLEAN ALL"
echo   This can take hours. Do not unplug the drive while it runs.
call :CONFIRM
if errorlevel 2 goto SELECT
if errorlevel 1 goto BACK
>"%DPS%" echo select disk %DISK%
>>"%DPS%" echo attributes disk clear readonly
>>"%DPS%" echo clean all
call :RUN
if errorlevel 1 goto BACK
echo        The drive is empty now. Use option 6 to make it usable.
goto BACK

:FORMAT
call :HEADER "CLEAN AND FORMAT"
echo     [1] exFAT    recommended, works on Windows and Mac
echo     [2] NTFS     Windows only features, large files
echo     [3] FAT32    older devices, drives up to 32 GB
echo     [4] Cancel
echo.
choice /c 1234 /n /m "  File system: "
set "PICK=%ERRORLEVEL%"
set "FS="
if "%PICK%"=="1" set "FS=exfat"
if "%PICK%"=="2" set "FS=ntfs"
if "%PICK%"=="3" set "FS=fat32"
if not defined FS goto MENU
if not "%FS%"=="fat32" goto FORMAT_NAME
if "%I_OVER32%"=="0" goto FORMAT_NAME
echo.
echo   [!] This drive is over 32 GB, so DiskPart cannot use FAT32.
echo       Choose exFAT or NTFS.
goto BACK
:FORMAT_NAME
echo.
call :ASKNAME
if not defined NEWNAME set "NEWNAME=USB_DRIVE"
set "TABLE=mbr"
if "%I_OVER2T%"=="1" set "TABLE=gpt"
echo   New format : %FS%, %TABLE%, name %NEWNAME%
call :CONFIRM
if errorlevel 2 goto SELECT
if errorlevel 1 goto BACK
>"%DPS%" echo select disk %DISK%
>>"%DPS%" echo attributes disk clear readonly
>>"%DPS%" echo clean
if "%TABLE%"=="mbr" >>"%DPS%" echo convert mbr noerr
if "%TABLE%"=="gpt" >>"%DPS%" echo convert gpt
>>"%DPS%" echo create partition primary
>>"%DPS%" echo format fs=%FS% label="%NEWNAME%" quick
>>"%DPS%" echo assign noerr
call :RUN
goto BACK


rem ==============================================================
rem  MANAGE
rem ==============================================================

:DETAILS
call :HEADER "DISK DETAILS"
call :VERIFY
if errorlevel 1 goto SELECT
>"%DPS%" echo select disk %DISK%
>>"%DPS%" echo detail disk
>>"%DPS%" echo list partition
call :RUN
goto BACK

:CHECK
call :HEADER "CHECK AND REPAIR"
call :WRITABLE
if errorlevel 2 goto SELECT
if errorlevel 1 goto BACK
echo   Close any files open on %I_LTR% before you continue.
echo.
choice /c YN /n /m "  Check %I_LTR% and fix errors now? [Y/N] "
if errorlevel 2 goto MENU
echo.
chkdsk %I_LTR% /f
set "RC=%ERRORLEVEL%"
echo.
if "%RC%"=="0" echo   [OK] No errors found.
if "%RC%"=="1" echo   [OK] Errors were found and fixed.
if "%RC%"=="2" echo   [OK] Check finished. No repair was made.
if "%RC%"=="3" echo   [FAILED] The drive could not be checked or repaired.
goto BACK

:RENAME
call :HEADER "RENAME DRIVE"
call :WRITABLE
if errorlevel 2 goto SELECT
if errorlevel 1 goto BACK
call :ASKNAME
if not defined NEWNAME goto NOCHANGE
powershell -NoProfile -Command "try{Set-Volume -DriveLetter $env:I_LTR[0] -NewFileSystemLabel $env:NEWNAME -ErrorAction Stop}catch{Write-Host $_.Exception.Message; exit 1}"
if errorlevel 1 goto RENAMEFAIL
echo   [OK] The drive is now named %NEWNAME%
goto BACK
:RENAMEFAIL
echo   [FAILED] The drive could not be renamed.
goto BACK

:LETTER
call :HEADER "CHANGE DRIVE LETTER"
call :VERIFY
if errorlevel 1 goto SELECT
if "%I_LTR%"=="none" goto NOLETTER
echo   Current letter: %I_LTR%
echo.
set "REPLY="
set /p "REPLY=  New letter, D to Z (Enter = cancel): "
if not defined REPLY goto NOCHANGE
set "REPLY=%REPLY:"=%"
if not defined REPLY goto NOCHANGE
set "NEWLTR="
for %%L in (D E F G H I J K L M N O P Q R S T U V W X Y Z) do if /i "%REPLY%"=="%%L" set "NEWLTR=%%L"
if not defined NEWLTR goto BADLETTER
if exist %NEWLTR%:\ goto USEDLETTER
>"%DPS%" echo select volume %I_LTR:~0,1%
>>"%DPS%" echo assign letter=%NEWLTR%
call :RUN
goto BACK
:BADLETTER
echo.
echo   [!] Type one letter from D to Z.
goto BACK
:USEDLETTER
echo.
echo   [!] %NEWLTR%: is already in use.
goto BACK

:EJECT
call :HEADER "SAFELY EJECT"
call :VERIFY
if errorlevel 1 goto SELECT
if "%I_LTR%"=="none" goto NOLETTER
echo   Ejecting %I_LTR% ...
powershell -NoProfile -Command "$s=New-Object -ComObject Shell.Application; $i=$s.Namespace(17).ParseName($env:I_LTR); if($i){$i.InvokeVerb('Eject')}; Start-Sleep -Seconds 5; if(Test-Path ($env:I_LTR+'\')){exit 1}"
if errorlevel 1 goto EJECTFAIL
echo.
echo   [OK] You can unplug the drive now.
echo.
pause
goto SELECT
:EJECTFAIL
echo.
echo   [FAILED] The drive is still in use. Close open files and try
echo            again, or use the USB icon on the taskbar.
goto BACK

:NOLETTER
echo   [!] This drive has no letter. Use option 6 to format it first.
goto BACK

:NOCHANGE
echo.
echo   Cancelled. Nothing was changed.
goto BACK


rem ==============================================================
rem  RETURN AND EXIT
rem ==============================================================

:BACK
echo.
echo  --------------------------------------------------------------
pause
goto MENU

:END
if exist "%DPS%" del "%DPS%" >nul 2>&1
color
endlocal
exit /b 0


rem ==============================================================
rem  SUBROUTINES
rem ==============================================================

:HEADER
cls
echo.
echo  ==============================================================
echo   %~1
echo  ==============================================================
echo   Disk %DISK% - %SIG%
echo  --------------------------------------------------------------
echo.
exit /b 0

rem Reads the drive into I_ variables. I_SIG stays empty when the
rem disk is missing, not USB, or a boot/system disk.
:LOAD
set "I_SIG="
set "I_RO=unknown"
set "I_STYLE=unknown"
set "I_HEALTH=unknown"
set "I_OVER32=0"
set "I_OVER2T=0"
set "I_LTR=none"
set "I_FS=none"
set "I_LABEL=none"
set "I_FREE=unknown"
for /f "usebackq tokens=1* delims==" %%A in (`powershell -NoProfile -Command "$d=Get-Disk -Number $env:DISK -ErrorAction SilentlyContinue; if($d -and $d.BusType -eq 'USB' -and -not $d.IsBoot -and -not $d.IsSystem){'SIG='+(($d.FriendlyName+' - '+[math]::Round($d.Size/1GB,1)+' GB - SN '+$d.SerialNumber) -replace '[^a-zA-Z0-9 ._-]','').Trim(); 'RO='+$(if($d.IsReadOnly){'YES'}else{'NO'}); 'STYLE='+$d.PartitionStyle; 'HEALTH='+$d.HealthStatus; 'OVER32='+[int]($d.Size -gt 32GB); 'OVER2T='+[int]($d.Size -gt 2TB); $p=@(Get-Partition -DiskNumber $d.Number -ErrorAction SilentlyContinue | Where-Object {[int]$_.DriveLetter -gt 0})[0]; if($p){'LTR='+$p.DriveLetter+':'; $v=Get-Volume -DriveLetter $p.DriveLetter -ErrorAction SilentlyContinue; if($v){if($v.FileSystem){'FS='+$v.FileSystem}; $n=($v.FileSystemLabel -replace '[^a-zA-Z0-9 ._-]','').Trim(); if($n){'LABEL='+$n}; 'FREE='+[math]::Round($v.SizeRemaining/1GB,1)+' GB of '+[math]::Round($v.Size/1GB,1)+' GB'}}}"`) do set "I_%%A=%%B"
set "I_PC=OFF"
reg query "%POLICY%" /v WriteProtect 2>nul | find "0x1" >nul
if not errorlevel 1 set "I_PC=ON"
exit /b 0

rem Disk numbers can change when drives are swapped, so check that
rem the number still points at the drive that was selected.
:VERIFY
call :LOAD
if not defined I_SIG goto CHANGED
if not "%I_SIG%"=="%SIG%" goto CHANGED
exit /b 0
:CHANGED
echo.
echo   [!] The drive was removed or changed. Please select it again.
echo.
pause
exit /b 1

rem Returns 0 = ready, 1 = not possible, 2 = drive changed
:WRITABLE
call :VERIFY
if errorlevel 1 exit /b 2
if "%I_LTR%"=="none" goto W_NOLETTER
if "%I_RO%"=="YES" goto W_READONLY
exit /b 0
:W_NOLETTER
echo   [!] This drive has no letter. Use option 6 to format it first.
exit /b 1
:W_READONLY
echo   [!] The drive is read-only. Use option 2 to clear it first.
exit /b 1

rem Sets NEWNAME, cleaned to safe characters and 11 at most
:ASKNAME
set "NEWNAME="
set "REPLY="
set /p "REPLY=  Drive name, up to 11 letters or digits: "
if not defined REPLY exit /b 0
for /f "usebackq delims=" %%A in (`powershell -NoProfile -Command "$n=($env:REPLY -replace '[^a-zA-Z0-9 _-]','').Trim(); if($n.Length -gt 11){$n=$n.Substring(0,11).Trim()}; $n"`) do set "NEWNAME=%%A"
exit /b 0

rem Returns 0 = go ahead, 1 = cancelled, 2 = drive changed
:CONFIRM
if "%I_PC%"=="ON" goto C_LOCKED
color 0C
echo.
echo  **************************  WARNING  *************************
echo   ALL DATA on this drive will be permanently deleted:
echo.
echo   Disk %DISK% - %SIG%
echo   Letter %I_LTR%   Name %I_LABEL%
echo  **************************************************************
echo.
set "REPLY="
set /p "REPLY=  Type ERASE to continue, or press Enter to cancel: "
color 0B
if not defined REPLY goto C_CANCEL
set "REPLY=%REPLY:"=%"
if not "%REPLY%"=="ERASE" goto C_CANCEL
call :VERIFY
if errorlevel 1 exit /b 2
exit /b 0
:C_LOCKED
echo.
echo   [!] PC-wide write protection is ON. Use option 8, reconnect
echo       the drive, then try again.
exit /b 1
:C_CANCEL
echo.
echo   Cancelled. Nothing was changed.
exit /b 1

:RUN
echo.
echo   Working, please wait...
diskpart /s "%DPS%"
set "RC=%ERRORLEVEL%"
del "%DPS%" >nul 2>&1
powershell -NoProfile -Command "Update-HostStorageCache" >nul 2>&1
echo.
if "%RC%"=="0" goto RUNOK
echo   [FAILED] DiskPart returned error %RC%. See the message above.
exit /b 1
:RUNOK
echo   [OK] DiskPart finished without errors.
exit /b 0
