# SMS helper library for TDTECH MT5711_CN USB dongle
# Serial port: PC UI interface (auto-detected COMx), AT commands, PDU mode with UCS2 (Chinese support)
# Tested on Windows PowerShell 5.1

$script:SmsCom = 'AUTO'

function Find-PcuiComPort {
    $ports = Get-CimInstance Win32_PnPEntity | Where-Object {
        $_.Name -match 'PC UI' -and $_.PNPDeviceID -match 'VID_3466'
    }
    if (-not $ports) {
        $ports = Get-CimInstance Win32_PnPEntity | Where-Object { $_.Name -match 'PC UI' }
    }
    foreach ($p in $ports) {
        if ($p.Name -match 'COM\d+') {
            return $matches[0]
        }
    }
    throw 'No PC UI COM port found. Install the driver first, then check Device Manager > Ports (COM & LPT).'
}

# GSM 7-bit default alphabet
$script:gsm7map = @(
    '@','£','$','¥','è','é','ù','ì','ò','Ç',"`n",'Ø','ø',"`r",'Å','å',
    'Δ','_','Φ','Γ','Λ','Ω','Π','Ψ','Σ','Θ','Ξ','<ESC>','Æ','æ','ß','É',
    ' ','!','"','#','¤','%','&',"'",'(',')','*','+',',','-','.','/',
    '0','1','2','3','4','5','6','7','8','9',':',';','<','=','>','?',
    '¡','A','B','C','D','E','F','G','H','I','J','K','L','M','N','O',
    'P','Q','R','S','T','U','V','W','X','Y','Z','Ä','Ö','Ñ','Ü','§',
    '¿','a','b','c','d','e','f','g','h','i','j','k','l','m','n','o',
    'p','q','r','s','t','u','v','w','x','y','z','ä','ö','ñ','ü','à'
)

function Open-SmsPort {
    param([string]$Com = $script:SmsCom)
    if (-not $Com -or $Com -eq 'AUTO') {
        $Com = Find-PcuiComPort
        Write-Host "Detected PC UI port: $Com"
    }
    $sp = New-Object System.IO.Ports.SerialPort($Com, 115200, [System.IO.Ports.Parity]::None, 8, [System.IO.Ports.StopBits]::One)
    $sp.Handshake = [System.IO.Ports.Handshake]::None
    $sp.ReadTimeout = 1500
    $sp.WriteTimeout = 1500
    # IMPORTANT: DTR reset is required to wake this modem's AT interface
    $sp.DtrEnable = $false
    $sp.RtsEnable = $false
    $sp.Open()
    Start-Sleep -Milliseconds 300
    $sp.DtrEnable = $true
    $sp.RtsEnable = $true
    Start-Sleep -Milliseconds 600
    $sp.DiscardInBuffer()
    $sp.DiscardOutBuffer()
    return $sp
}

function Close-SmsPort {
    param($sp)
    if ($null -eq $sp) { return }
    try { if ($sp.IsOpen) { $sp.DtrEnable = $false; $sp.RtsEnable = $false; $sp.Close() } } catch { }
    try { $sp.Dispose() } catch { }
}

function Invoke-At {
    param($sp, [string]$Command, [int]$WaitMs = 2500)
    $sp.Write($Command + "`r`n")
    $start = Get-Date
    $buf = ''
    while (((Get-Date) - $start).TotalMilliseconds -lt $WaitMs) {
        Start-Sleep -Milliseconds 60
        try { $buf += $sp.ReadExisting() } catch { }
        if ($buf -match '(?m)^\s*(OK|ERROR|\+CME ERROR|\+CMS ERROR|COMMAND NOT SUPPORT)') {
            Start-Sleep -Milliseconds 180
            try { $buf += $sp.ReadExisting() } catch { }
            break
        }
    }
    return $buf
}

function ConvertTo-Ucs2Hex {
    param([string]$Text)
    return (($Text.ToCharArray() | ForEach-Object { '{0:X4}' -f [int]$_ }) -join '')
}

function ConvertFrom-Ucs2Hex {
    param([string]$Hex)
    $h = $Hex -replace '[^0-9A-Fa-f]', ''
    if ($h.Length % 2 -ne 0) { $h += '0' }
    $bytes = New-Object byte[] ($h.Length / 2)
    for ($i = 0; $i -lt $bytes.Length; $i++) {
        $bytes[$i] = [Convert]::ToByte($h.Substring($i * 2, 2), 16)
    }
    return [Text.Encoding]::BigEndianUnicode.GetString($bytes)
}

function ConvertFrom-Gsm7 {
    param([string]$Hex, [int]$Septets)
    $h = $Hex -replace '[^0-9A-Fa-f]', ''
    $bytes = New-Object byte[] ($h.Length / 2)
    for ($i = 0; $i -lt $bytes.Length; $i++) {
        $bytes[$i] = [Convert]::ToByte($h.Substring($i * 2, 2), 16)
    }
    $map = $script:gsm7map
    $out = ''
    $bit = 0
    for ($i = 0; $i -lt $Septets; $i++) {
        $v = 0
        for ($j = 0; $j -lt 7; $j++) {
            $bp = [int][math]::Floor($bit / 8)
            $bo = $bit % 8
            if ($bp -lt $bytes.Length) { $v += (($bytes[$bp] -shr $bo) -band 1) -shl $j }
            $bit++
        }
        if ($v -lt $map.Count) { $out += $map[$v] } else { $out += '?' }
    }
    return $out
}

function ConvertFrom-Scts {
    param([string]$Hex)
    try {
        $s = ''
        for ($i = 0; $i -lt 7; $i++) {
            $b = $Hex.Substring($i * 2, 2)
            $s += $b[1].ToString() + $b[0].ToString()
        }
        return "20$($s.Substring(0,2))-$($s.Substring(2,2))-$($s.Substring(4,2)) $($s.Substring(6,2)):$($s.Substring(8,2)):$($s.Substring(10,2))"
    } catch { return $Hex }
}

function Format-SmsAddress {
    param([string]$Number)
    $ton = '81'
    if ($Number -match '^\+') { $ton = '91'; $Number = $Number.Substring(1) }
    $digits = $Number -replace '\D', ''
    $len = $digits.Length
    $d = $digits
    if ($d.Length % 2 -eq 1) { $d += 'F' }
    $ca = $d.ToCharArray()
    $swapped = ''
    for ($i = 0; $i -lt $ca.Length; $i += 2) {
        $swapped += $ca[$i + 1].ToString() + $ca[$i].ToString()
    }
    return @{ Len = $len; Ton = $ton; Value = $swapped }
}

function Format-ScaField {
    param([string]$Sca)
    if (-not $Sca) { return '00' }   # use SMSC stored on SIM
    $a = Format-SmsAddress $Sca
    $numBytes = [int][math]::Ceiling($a.Len / 2)
    $total = $numBytes + 1
    return ('{0:X2}' -f $total) + $a.Ton + $a.Value
}

function New-SmsSubmitPdu {
    param([string]$Number, [string]$Text, [string]$Sca = '')
    $scaField = Format-ScaField $Sca
    $addr = Format-SmsAddress $Number
    $pduType = '11'      # SMS-SUBMIT, relative VP
    $mr = '00'
    $da = ('{0:X2}' -f $addr.Len) + $addr.Ton + $addr.Value
    $tpPid = '00'
    $dcs = '08'          # UCS2 (Chinese supported)
    $vp = 'AA'           # 4 days
    $ud = ConvertTo-Ucs2Hex $Text
    $udl = ('{0:X2}' -f ($ud.Length / 2))
    $body = $pduType + $mr + $da + $tpPid + $dcs + $vp + $udl + $ud
    return @{
        Pdu        = $scaField + $body
        BodyLen    = $body.Length / 2
        Ucs2Chars  = $ud.Length / 4
        DataBytes  = $ud.Length / 2
    }
}

function Get-DeliverFromPdu {
    param([string]$Pdu)
    $h = ($Pdu -replace '[^0-9A-Fa-f]', '').ToUpper()
    try {
        $p = 0
        $scaLen = [Convert]::ToInt32($h.Substring($p, 2), 16); $p += 2
        $p += $scaLen * 2
        $mti = [Convert]::ToInt32($h.Substring($p, 2), 16); $p += 2
        $oaLen = [Convert]::ToInt32($h.Substring($p, 2), 16); $p += 2
        $oaType = $h.Substring($p, 2); $p += 2
        $oaBytes = [int][math]::Ceiling($oaLen / 2)
        $oaHex = $h.Substring($p, $oaBytes * 2); $p += $oaBytes * 2
        $ca = $oaHex.ToCharArray(); $orig = ''
        for ($i = 0; $i -lt $ca.Length; $i += 2) { $orig += $ca[$i + 1].ToString() + $ca[$i].ToString() }
        $from = $orig -replace 'F$', ''
        if ($oaType -eq '91') { $from = '+' + $from }
        $tpPid = $h.Substring($p, 2); $p += 2
        $dcs = [Convert]::ToInt32($h.Substring($p, 2), 16); $p += 2
        $scts = $h.Substring($p, 14); $p += 14
        $udl = [Convert]::ToInt32($h.Substring($p, 2), 16); $p += 2
        if (($mti -band 0x40) -ne 0) {
            $udhl = [Convert]::ToInt32($h.Substring($p, 2), 16); $p += 2
            $p += $udhl * 2
            $udl -= ($udhl + 1)
        }
        $ud = $h.Substring($p)
        $text = ''
        $dcsCode = $dcs -band 0x0C
        if ($dcsCode -eq 0x08) { $text = ConvertFrom-Ucs2Hex $ud }
        elseif ($dcsCode -eq 0x00) { $text = ConvertFrom-Gsm7 $ud $udl }
        else { $text = "[DCS=$($dcs.ToString('X2'))] $ud" }
        return @{ From = $from; Time = (ConvertFrom-Scts $scts); Text = $text; Dcs = $dcs }
    } catch {
        return @{ From = ''; Time = ''; Text = "[PDU decode error: $($_.Exception.Message)]"; Dcs = 0 }
    }
}

function Send-Sms {
    param($sp, [string]$Number, [string]$Text, [string]$Sca = '', [int]$TimeoutMs = 30000, [switch]$TextMode)
    $null = Invoke-At $sp 'AT+CMGF=0' 1500

    if ($TextMode) {
        $null = Invoke-At $sp 'AT+CSCS="UCS2"' 1500
        $numHex = ConvertTo-Ucs2Hex $Number
        $txtHex = ConvertTo-Ucs2Hex $Text
        $sp.Write("AT+CMGS=`"$numHex`"`r`n")
    } else {
        $info = New-SmsSubmitPdu -Number $Number -Text $Text -Sca $Sca
        $sp.Write("AT+CMGS=$($info.BodyLen)`r`n")
    }

    $prompt = ''
    $start = Get-Date
    while (((Get-Date) - $start).TotalMilliseconds -lt 6000) {
        Start-Sleep -Milliseconds 50
        try { $prompt += $sp.ReadExisting() } catch { }
        if ($prompt -match '>') { break }
    }
    if ($prompt -notmatch '>') {
        return @{ Success = $false; Mr = ''; Message = ('NO_CMGS_PROMPT: ' + ($prompt -replace "`r", '' -replace "`n", '|')) }
    }
    $sp.DiscardInBuffer()

    if ($TextMode) { $sp.Write($txtHex + [char]26) }
    else { $sp.Write($info.Pdu + [char]26) }

    $resp = ''
    $start = Get-Date
    while (((Get-Date) - $start).TotalMilliseconds -lt $TimeoutMs) {
        Start-Sleep -Milliseconds 100
        try { $resp += $sp.ReadExisting() } catch { }
        if ($resp -match '(?m)^\s*(OK|ERROR|\+CMS ERROR|\+CME ERROR)') { break }
    }
    $ok = $resp -match '(?m)^\s*OK'
    $mr = ''
    if ($resp -match '\+CMGS:\s*(\d+)') { $mr = $Matches[1] }
    $clean = ($resp -replace "`r", '' -replace "`n", ' | ').Trim()
    if ($ok) { $clean = "SENT (MR=$mr). $clean" }
    return @{ Success = $ok; Mr = $mr; Message = $clean }
}

function Get-SmsList {
    param($sp, [string]$Status = 'ALL', [int]$WaitMs = 5000)
    $null = Invoke-At $sp 'AT+CMGF=0' 1500
    $r = Invoke-At $sp "AT+CMGL=`"$Status`"" $WaitMs
    $lines = $r -split "`r?`n"
    $result = @()
    $pending = $null
    foreach ($line in $lines) {
        if ($line -match '^\+CMGL:\s*(\d+),(.*)$') {
            $parts = $Matches[2] -split ','
            $pending = @{
                Index = [int]$Matches[1]
                Stat  = ($parts[0] -replace '"', '').Trim()
                From  = ($parts[1] -replace '"', '').Trim()
                Time  = ($parts[3] -replace '"', '').Trim()
            }
        } elseif ($null -ne $pending -and $line -match '^[0-9A-Fa-f]{16,}$') {
            $dec = Get-DeliverFromPdu $line
            $result += [pscustomobject]@{
                Index = $pending.Index
                Stat  = $pending.Stat
                From  = if ($dec.From) { $dec.From } else { $pending.From }
                Time  = if ($dec.Time) { $dec.Time } else { $pending.Time }
                Text  = $dec.Text
                Pdu   = $line
            }
            $pending = $null
        }
    }
    return $result
}

function Read-Sms {
    param($sp, [int]$Index, [int]$WaitMs = 3500)
    $r = Invoke-At $sp "AT+CMGR=$Index" $WaitMs
    $lines = $r -split "`r?`n"
    $meta = $null
    foreach ($line in $lines) {
        if ($line -match '^\+CMGR:\s*(\d+),(.*)$') {
            $parts = $Matches[2] -split ','
            $meta = @{
                Index = [int]$Matches[1]
                Stat  = ($parts[0] -replace '"', '').Trim()
                From  = ($parts[1] -replace '"', '').Trim()
                Time  = ($parts[3] -replace '"', '').Trim()
            }
        } elseif ($null -ne $meta -and $line -match '^[0-9A-Fa-f]{16,}$') {
            $dec = Get-DeliverFromPdu $line
            return [pscustomobject]@{
                Index = $meta.Index
                Stat  = $meta.Stat
                From  = if ($dec.From) { $dec.From } else { $meta.From }
                Time  = if ($dec.Time) { $dec.Time } else { $meta.Time }
                Text  = $dec.Text
                Pdu   = $line
            }
        }
    }
    return $null
}

function Remove-Sms {
    param($sp, [int]$Index, [int]$Flag = 0)
    return Invoke-At $sp "AT+CMGD=$Index,$Flag" 2500
}

function Get-SmsStatus {
    param($sp)
    $out = [ordered]@{}
    $out['SIM']     = ((Invoke-At $sp 'AT+CPIN?' 1500) -replace "`r|`n", ' ').Trim()
    $out['Signal']  = ((Invoke-At $sp 'AT^HCSQ?' 1500) -replace "`r|`n", ' ').Trim()
    $out['Network'] = ((Invoke-At $sp 'AT+CEREG?' 1500) -replace "`r|`n", ' ').Trim()
    $out['Operator'] = ((Invoke-At $sp 'AT+COPS?' 1500) -replace "`r|`n", ' ').Trim()
    $out['Storage'] = ((Invoke-At $sp 'AT+CPMS?' 1500) -replace "`r|`n", ' ').Trim()
    $out['SMSC']    = ((Invoke-At $sp 'AT+CSCA?' 1500) -replace "`r|`n", ' ').Trim()
    $out['Mode']    = ((Invoke-At $sp 'AT+CMGF?' 1500) -replace "`r|`n", ' ').Trim()
    return $out
}
