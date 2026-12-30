@echo off
title TDTECH MT5711_CN SMS Tool
cd /d "%~dp0"

:MENU
cls
echo ============================================
echo          TDTECH USB SMS Tool  (auto COM port)
echo ============================================
echo   1. Status  (SIM / Signal / Operator / SMSC)
echo   2. Send SMS
echo   3. Inbox list
echo   4. Read a message
echo   5. Delete a message
echo   6. Monitor new SMS (live)
echo   7. Start GUI
echo   0. Exit
echo ============================================
set /p CH=Select [0-7]:

if "%CH%"=="1" goto STATUS
if "%CH%"=="2" goto SEND
if "%CH%"=="3" goto LIST
if "%CH%"=="4" goto READ
if "%CH%"=="5" goto DELETE
if "%CH%"=="6" goto MONITOR
if "%CH%"=="7" goto GUI
if "%CH%"=="0" exit
goto MENU

:STATUS
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0sms.ps1" status
pause
goto MENU

:SEND
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0sms.ps1" send
pause
goto MENU

:LIST
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0sms.ps1" list
pause
goto MENU

:READ
set /p IDX=Index number: 
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0sms.ps1" read -Index %IDX%
pause
goto MENU

:DELETE
set /p IDX=Index to delete: 
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0sms.ps1" delete -Index %IDX%
pause
goto MENU

:MONITOR
set /p SEC=Seconds (default 120): 
if "%SEC%"=="" set SEC=120
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0sms.ps1" monitor -Seconds %SEC%
pause
goto MENU

:GUI
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0sms_gui.ps1"
goto MENU
