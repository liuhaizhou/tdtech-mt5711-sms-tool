# TDTECH MT5711_CN USB SMS & AT Toolkit

Windows serial toolkit for the **TDTECH MT5711_CN 5G RedCap USB dongle** (`VID_3466:PID_3301`, PC UI interface `MI_03`). Sends/receives SMS (PDU/UCS2, Chinese supported) and queries firmware version / signal / SIM status over standard AT commands, without interfering with the RNDIS data connection.

## Quick start

1. Insert the dongle, right-click `install_driver.bat` → **Run as administrator**.
   Confirm `TDTECH Connect - PC UI Interface (Interface 3) (COMx)` appears under Device Manager → Ports.
   If not, see `README.md` method B (Zadig → `USB Serial (CDC)` on interface 3 only).
2. Verify AT communication:
   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File at_query.ps1
   ```
3. Double-click `SMS工具菜单.bat` for the interactive menu, or run directly:
   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File sms.ps1 status
   powershell -NoProfile -ExecutionPolicy Bypass -File sms.ps1 send -To 13800138000 -Text "hello"
   powershell -NoProfile -ExecutionPolicy Bypass -File sms.ps1 list
   ```

The COM port is auto-detected (`-Com COMx` overrides). Opening the port performs a DTR low→high reset, which this modem requires before answering AT commands.

`+CME ERROR: 10` / `NOSERVICE` means no SIM card detected — insert a SIM and retry.

## Contents

| File | Purpose |
|---|---|
| `SMS工具菜单.bat` | ASCII menu launcher (options 1–7) |
| `sms.ps1`, `sms_lib.ps1` | CLI SMS tool + PDU codec |
| `sms_gui.ps1` | WinForms GUI |
| `at_query.ps1`, `at_diag.ps1`, `at_extra.ps1`, `sms_probe.ps1` | AT diagnostics |
| `install_driver.bat`, `driver_x64/` | WHQL-signed Windows drivers (see `NOTICE.md`) |
| `zadig.ini` | Preconfigured Zadig options |
| `fetch_tools.ps1` | Download & verify official PuTTY / Zadig |

Scripts are MIT licensed; bundled drivers are third-party signed binaries — see `NOTICE.md` and full `README.md`.
