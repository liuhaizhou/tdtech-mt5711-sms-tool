$ErrorActionPreference = 'Continue'

$com = 'COM6'
$bauds = @(115200, 9600, 460800, 921600, 57600, 38400)

foreach ($baud in $bauds) {
    "=== TRY BAUD=$baud ==="
    $sp = $null
    try {
        $sp = New-Object System.IO.Ports.SerialPort($com, $baud, [System.IO.Ports.Parity]::None, 8, [System.IO.Ports.StopBits]::One)
        $sp.Handshake = [System.IO.Ports.Handshake]::None
        $sp.ReadTimeout = 800
        $sp.WriteTimeout = 800
        $sp.DtrEnable = $false
        $sp.RtsEnable = $false
        $sp.Open()
        Start-Sleep -Milliseconds 300
        # DTR toggle to wake module
        $sp.DtrEnable = $true
        $sp.RtsEnable = $true
        Start-Sleep -Milliseconds 400
        $sp.DiscardInBuffer()
        $sp.DiscardOutBuffer()

        # Send AT several times with both \r and \r\n
        foreach ($i in 1..3) {
            $sp.Write("AT`r`n")
            Start-Sleep -Milliseconds 500
            $got = ''
            try { $got = $sp.ReadExisting() } catch { }
            if ($got.Length -gt 0) {
                "  reply[$i]=" + (($got -replace "`r",'' -replace "`n",' | ').Trim())
            } else {
                "  reply[$i]=<none>"
            }
        }
        "  BytesToRead=$($sp.BytesToRead) CD=$($sp.CDHolding) CTS=$($sp.CtsHolding) DSR=$($sp.DsrHolding)"
    } catch {
        "  OPEN_ERR=$($_.Exception.Message)"
    } finally {
        if ($sp -and $sp.IsOpen) {
            $sp.DtrEnable = $false
            $sp.RtsEnable = $false
            $sp.Close()
        }
        if ($sp) { $sp.Dispose() }
    }
}
'DONE'
