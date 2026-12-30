# Third-Party Notices

## Bundled Windows drivers (`driver_x64/`)

The files under `driver_x64/` are **third-party, Microsoft WHQL-signed driver binaries**,

- `vd_cdcacm.sys` / `vd_cdcacm.cat` / `vd_cdcacm.inf` — USB CDC ACM serial driver
- `vd_wwanecm.sys` / `vd_wwanecm.cat` / `vd_wwanecm.inf` — WWAN ECM network driver
- `vd_usbenumfilter.sys` / `vd_usbenumfilter.cat`, `vd_busfilter.inf`, `vd_cdcmdm.inf`
- `WdfCoInstaller01009.dll`, `winusbcoinstaller2.dll`

**Origin:** extracted from the publicly shared `lr-e231u.zip` archive (Lierda LR-E231U / MT5710-series documentation package, mirrored at 12520.net). The INF declares `USB\VID_3466&Subclass_06&Prot_12`, matching the PC UI interface of the TDTECH MT5711_CN (`VID_3466:PID_3301`) dongle.

**Signature:** `Microsoft Windows Hardware Compatibility Publisher` (WHQL, valid).

**Copyright:** all rights in these binaries belong to their original vendor(s). They are NOT covered by this repository's MIT license. No warranty is provided. Redistribution may be restricted by the original vendor's license and applicable law; keep this repository private unless you have confirmed redistribution rights.

## External tools (not bundled)

- **Zadig** © Akeo Consulting — https://zadig.akeo.ie/ (MIT / GPL components, see upstream)
- **PuTTY** © Simon Tatham — https://www.chiark.greenend.org.uk/~sgtatham/putty/ (MIT)

These are downloaded on demand by `fetch_tools.ps1` from their official distribution points and verified by SHA-256 / Authenticode signature.
