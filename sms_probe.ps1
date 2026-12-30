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
            Start-Sleep -Milliseconds 250
            try { $buf += $sp.ReadExisting() } catch { }
            break
        }
    }
    $clean = ($buf -replace '\r', '' -replace '\n', ' | ').Trim()
    ">>> $cmd`n<<< $clean"
}

Q 'AT+CMGF=?'
Q 'AT+CMGF?'
Q 'AT+CSCS=?'
Q 'AT+CSCS?'
Q 'AT+CSCA?'
Q 'AT+CPMS?'
Q 'AT+CMGL=?'
Q 'AT+CMGR=?'
Q 'AT+CMGS=?'
Q 'AT+CMGD=?'
Q 'AT+CNMI=?'
Q 'AT+CSMP?'
Q 'AT+CMSS=?'
$sp.Close()
