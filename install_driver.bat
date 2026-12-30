@echo off
echo Installing signed MT5710 drivers (run as Administrator)...
pnputil /add-driver "%~dp0vd_cdcacm.inf" /install
pnputil /add-driver "%~dp0vd_wwanecm.inf" /install
pnputil /add-driver "%~dp0vd_busfilter.inf" /install
pnputil /scan-devices
echo.
echo Done. Check Device Manager: Ports (COM ^& LPT) for "TDTECH Connect - PC UI Interface (COMx)".
pause
