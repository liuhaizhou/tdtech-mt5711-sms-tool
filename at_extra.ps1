$ErrorActionPreference = 'Continue'
$com = 'COM6'
$sp = New-Object System.IO.Ports.SerialPort($com, 115200, [System.IO.Ports.Parity]::None, 8, [System.IO.Ports.StopBits]::One)
$sp.Handshake = [System.IO.Ports.Handshake]::None
$sp.ReadTimeout = 1000; $sp.WriteTimeout = 1000
$sp.DtrEnable = $false; $sp.RtsEnable = $false
$sp.Open(); Start-Sleep -Milliseconds 300
$sp.DtrEnable = $true; $sp.RtsEnable = $true; Start-Sleep -Milliseconds 500
$sp.DiscardInBuffer(); $sp.DiscardOutBuffer()

function Q([string]$cmd, [int]$waitMs = 1500) {
    $sp.Write($cmd + "`r`n")
    $start = Get-Date; $buf = ''
    while (((Get-Date) - $start).TotalMilliseconds -lt $waitMs) {
        Start-Sleep -Milliseconds 80
        try { $buf += $sp.ReadExisting() } catch { }
        if ($buf -match 'OK|ERROR|CME ERROR|CMS ERROR|NOT SUPPORT') {
            Start-Sleep -Milliseconds 200
            try { $buf += $sp.ReadExisting() } catch { }
            break
        }
    }
    $clean = ($buf -replace '\r', '' -replace '\n', ' | ').Trim()
    ">>> $cmd`n<<< $clean"
}

'--- SIM STATUS ---'
Q 'AT^CPIN?'
Q 'AT+CPIN?'
Q 'AT^ICCID?'
Q 'AT+CCID'
Q 'AT^SIMLOCK?'
Q 'AT^CARDSTATUS?'
'--- NETWORK / SIGNAL ---'
Q 'AT^SYSINFO'
Q 'AT+CREG?'
Q 'AT^HCSQ?'
Q 'AT^RSSI?'
Q 'AT^LTECSQ?'
Q 'AT+COPS?'
Q 'AT^MEID'
Q 'AT+GSN'
Q 'AT+CIMI'
'--- BAND / MODE ---'
Q 'AT^SBAND?'
Q 'AT^BAND?'
Q 'AT^SETMODE?'
$sp.Close()
