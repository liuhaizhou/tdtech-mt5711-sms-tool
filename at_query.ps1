$ErrorActionPreference = 'Continue'

$ports = Get-CimInstance Win32_PnPEntity | Where-Object {
    $_.Name -match 'PC UI' -and $_.PNPDeviceID -match 'VID_3466'
}
if (-not $ports) {
    $ports = Get-CimInstance Win32_PnPEntity | Where-Object { $_.Name -match 'PC UI' }
}
if (-not $ports) {
    'NO_PCUI_COM_PORT_FOUND'
    Get-PnpDevice -PresentOnly | Where-Object { $_.Class -eq 'Ports' } | Select-Object FriendlyName,InstanceId | Format-Table -AutoSize | Out-String -Width 240
    exit 1
}

foreach ($p in $ports) {
    if ($p.Name -match 'COM\d+') {
        $com = $matches[0]
        break
    }
}
if (-not $com) { 'NO_COM_NUMBER'; exit 1 }
"USING_PORT=$com NAME=$($p.Name)"

$sp = New-Object System.IO.Ports.SerialPort($com, 115200, [System.IO.Ports.Parity]::None, 8, [System.IO.Ports.StopBits]::One)
$sp.Handshake = [System.IO.Ports.Handshake]::None
$sp.ReadTimeout = 1000
$sp.WriteTimeout = 1000
$sp.DtrEnable = $false
$sp.RtsEnable = $false
try {
    $sp.Open()
} catch {
    "OPEN_FAILED: $($_.Exception.Message)"
    exit 1
}
Start-Sleep -Milliseconds 300
# Wake the module: assert DTR/RTS after open (required by this CDC PC UI port)
$sp.DtrEnable = $true
$sp.RtsEnable = $true
Start-Sleep -Milliseconds 500
$sp.DiscardInBuffer()
$sp.DiscardOutBuffer()

function Send-At([string]$cmd, [int]$waitMs = 1500) {
    $sp.Write($cmd + "`r`n")
    $start = Get-Date
    $buf = ''
    $sawTerm = $false
    while (((Get-Date) - $start).TotalMilliseconds -lt $waitMs) {
        Start-Sleep -Milliseconds 80
        try { $buf += $sp.ReadExisting() } catch { }
        if ($buf -match 'OK|ERROR|CME ERROR|CMS ERROR') {
            $sawTerm = $true
            # keep reading a bit to capture multi-line responses
            Start-Sleep -Milliseconds 250
            try { $buf += $sp.ReadExisting() } catch { }
            break
        }
    }
    $clean = ($buf -replace '\r', '' -replace '\n', ' | ').Trim()
    ">>> $cmd"
    "<<< $clean"
    return $clean
}

Send-At 'AT' 2000 | Out-Null
Send-At 'ATE0' 1000 | Out-Null
'--- VERSION ---'
Send-At 'ATI' 1500
Send-At 'AT+CGMI' 1200
Send-At 'AT+CGMM' 1200
Send-At 'AT+CGMR' 1500
Send-At 'AT^VERSION?' 1500
'--- SIGNAL / NETWORK ---'
Send-At 'AT^HCSQ?' 1500
Send-At 'AT+CSQ' 1200
Send-At 'AT^SYSINFOEX?' 1500
Send-At 'AT+CEREG?' 1200
Send-At 'AT+COPS?' 1500
Send-At 'AT^MONSC' 2000
Send-At 'AT^HFREQINFO?' 1500
'--- SIM / IP / MODE ---'
Send-At 'AT+CPIN?' 1200
Send-At 'AT+CCID' 1200
Send-At 'AT+CGPADDR' 1500
Send-At 'AT^SETMODE?' 1200
Send-At 'AT^NDISSTATQRY?' 1200

$sp.Close()
