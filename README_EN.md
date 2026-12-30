# TDTECH MT5711_CN USB SMS & AT Toolkit

[简体中文](README.md) | English

A Windows serial toolkit for the **TDTECH / TD Tech MT5711_CN 5G RedCap USB dongle** (`VID_3466:PID_3301`, PC UI interface `MI_03`). It sends and receives SMS (PDU/UCS2, Chinese supported) and queries firmware version, signal quality, SIM and network status over standard AT commands — **without interfering with the RNDIS data connection**.

> This toolkit does not modify modem firmware and does not bypass carrier or cloud-control policies. It only uses the module's standard AT interface.

---

## 1. Supported hardware

| Item | Value |
|---|---|
| Device name | TDTECH Connect (`USB\VID_3466&PID_3301`) |
| Module | MT5711_CN (firmware example `V100R001C00B119`, software `2.1.9.1(H2150SP1C00)`) |
| AT channel | `TDTECH Connect - PC UI Interface (Interface 3)` — USB Class_ff / SubClass_06 / Prot_12 |
| Other interfaces | MI_00 = RNDIS network adapter, MI_02/04/05 = Application / Serial / GPS |
| OS | Windows 10 / 11, Windows PowerShell 5.1 (no extra runtime required) |

Other TDTECH / MT571x dongles sharing `VID_3466:PID_3301` will usually work too, but verify AT command support on your unit.

---

## 2. Repository layout

```
.
├── SMS工具菜单.bat        # Double-click menu launcher (recommended entry point)
├── sms.ps1                # CLI SMS tool
├── sms_gui.ps1            # WinForms graphical interface
├── sms_lib.ps1            # Core library: AT transport + PDU codec
├── sms_probe.ps1          # Probe supported SMS AT commands
├── at_query.ps1           # One-shot firmware / signal / SIM / network report
├── at_diag.ps1            # Serial port diagnostics (baud rate / DTR)
├── at_extra.ps1           # Additional SIM and network queries
├── install_driver.bat     # One-click WHQL driver install (Administrator)
├── zadig.ini              # Preconfigured Zadig options (fallback method)
├── driver_x64/            # Signed 64-bit USB serial / network drivers
├── fetch_tools.ps1        # Download and verify official PuTTY / Zadig
├── NOTICE.md              # Third-party driver provenance and licensing
├── SHA256SUMS.txt         # File integrity checksums
└── README.md / README_EN.md
```

---

## 3. Installation guide (3 steps)

### Step 1 — Install the driver so a COM port appears

**Method A (recommended): bundled WHQL-signed driver**

1. Plug in the USB dongle.
2. Right-click `install_driver.bat` → **Run as administrator**.
3. Open **Device Manager → Ports (COM & LPT)** and confirm:
   `TDTECH Connect - PC UI Interface (Interface 3) (COMx)`
   Note the `COMx` number (e.g. `COM6`). The tools auto-detect it, so manual configuration is unnecessary.

> The bundled drivers carry a valid `Microsoft Windows Hardware Compatibility Publisher` (WHQL) signature and are for 64-bit Windows only.

**Method B (fallback): Zadig → USB Serial (CDC)**

If no COM port appears after Method A:

1. Run `fetch_tools.ps1` to obtain official Zadig 2.9, or download it from https://zadig.akeo.ie/.
2. Run Zadig as Administrator and enable **Options → List All Devices**.
3. Select `TDTECH Connect - PC UI Interface (Interface 3)` in the dropdown. Confirm USB ID `3466:3301` and `MI=03`.
   **Do not select MI_00 (that is the RNDIS network adapter).**
4. Choose `USB Serial (CDC)` in the driver box and click **Install Driver / Replace Driver**. Wait for completion; do not unplug the dongle.
5. Verify `COMx` appears in Device Manager → Ports.

### Step 2 — Verify the AT channel

From the repository folder, run:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File at_query.ps1
```

You should see responses to `AT`, `ATI`, `AT+CGMI`, `AT+CGMM`, `AT+CGMR` with module identification. If you get `NO_PCUI_COM_PORT_FOUND`, go back to Step 1.

> **Important:** this modem's CDC PC UI port only answers AT commands after DTR is asserted (driven low then high when opening the port). All scripts in this repository perform that reset automatically. If you use a generic terminal emulator, toggle DTR after connecting. Baud rate is not critical for CDC (115200 / 9600 both work).

### Step 3 — Use the tools

**Easiest: double-click `SMS工具菜单.bat`**

```
1. Status        SIM / signal / operator / SMS center
2. Send SMS      Interactive prompt for number and text (Chinese supported)
3. Inbox list    List stored messages
4. Read          Read message by index
5. Delete        Delete message by index
6. Monitor       Live incoming SMS monitor
7. GUI           Launch WinForms interface
0. Exit
```

**Command line**

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File sms.ps1 status
powershell -NoProfile -ExecutionPolicy Bypass -File sms.ps1 send -To 13800138000 -Text "hello"
powershell -NoProfile -ExecutionPolicy Bypass -File sms.ps1 send -To +8613800138000 -Text "Chinese text" -Sca +8613800100500
powershell -NoProfile -ExecutionPolicy Bypass -File sms.ps1 list
powershell -NoProfile -ExecutionPolicy Bypass -File sms.ps1 read -Index 3
powershell -NoProfile -ExecutionPolicy Bypass -File sms.ps1 delete -Index 3
powershell -NoProfile -ExecutionPolicy Bypass -File sms.ps1 monitor -Seconds 120
```

The PC UI COM port is detected automatically. Use `-Com COM6` to override if needed.

---

## 4. Troubleshooting

| Symptom | Cause / Fix |
|---|---|
| No `COMx` in Device Manager | Driver missing; run `install_driver.bat` as Administrator, or use Zadig Method B with `USB Serial (CDC)` on interface 3 only |
| `+CME ERROR: 10` / `NOSERVICE` | **No SIM card detected** or poor card contact — not a driver issue. Insert the SIM and re-run `at_query.ps1` |
| Port opens but AT commands get no reply | Missing DTR reset; toggle DTR low→high after opening, or use the bundled scripts |
| `CMS ERROR` when sending | Run `status` to check the SMSC number, then pass `-Sca +86...` to `send` |
| Garbled Chinese text | The `.bat` menu is intentionally pure ASCII; all Chinese interaction happens inside PowerShell. PowerShell scripts are UTF-8 with BOM — do not re-save them without BOM |
| Long Chinese messages | UCS2 allows ~70 Chinese characters per SMS; split longer text into multiple messages |

---

## 5. External tools (not bundled)

To avoid redistributing third-party executables, download these from their official sources when needed:

- **PuTTY 0.85**: https://the.earth.li/~sgtatham/putty/latest/w64/putty.exe
  SHA-256 checksums: https://the.earth.li/~sgtatham/putty/latest/sha256sums
  Serial settings: `115200, 8N1`, no flow control; toggle DTR after opening.
- **Zadig 2.9**: https://github.com/pbatard/libwdi/releases/download/v1.5.1/zadig-2.9.exe
  Authenticode signer: `Akeo Consulting`.

Run `powershell -NoProfile -ExecutionPolicy Bypass -File fetch_tools.ps1` to download both into `./third_party/` with automatic checksum / signature verification.

---

## 6. License & disclaimer

- The `.ps1` scripts and `.bat` menu in this repository are original work licensed under the MIT License (see `LICENSE`).
- Files in `driver_x64/` are **third-party WHQL-signed binaries** and are NOT owned or MIT-licensed by the repository author. See `NOTICE.md` for provenance and redistribution restrictions; keep this repository private unless you have confirmed redistribution rights.
- Use of this toolkit may be subject to your carrier agreement and device warranty terms. The authors assume no liability for device damage, data loss, or compliance consequences.

Verify repository file integrity:

```powershell
Get-Content SHA256SUMS.txt | ForEach-Object {
    $h,$f = $_ -split '\s+',2
    $a = (Get-FileHash $f -Algorithm SHA256).Hash.ToLower()
    if ($a -eq $h.ToLower()) { "OK   $f" } else { "FAIL $f" }
}
```
