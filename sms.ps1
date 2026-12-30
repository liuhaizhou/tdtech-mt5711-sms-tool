<#
.SYNOPSIS
  TDTECH MT5711_CN USB dongle - SMS tool (send / list / read / delete / monitor / status)
.EXAMPLES
  .\sms.ps1 status
  .\sms.ps1 send -To 13800138000 -Text "测试短信 hello"
  .\sms.ps1 send -To +8613800138000 -Text "中文短信" -Sca +8613800100500
  .\sms.ps1 list
  .\sms.ps1 read -Index 3
  .\sms.ps1 delete -Index 3
  .\sms.ps1 monitor -Seconds 120
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true, Position = 0)]
    [ValidateSet('status', 'send', 'list', 'read', 'delete', 'monitor')]
    [string]$Action,

    [string]$To,
    [string]$Text,
    [string]$Sca = '',
    [int]$Index = 0,
    [int]$Seconds = 120,
    [string]$Com = 'AUTO',
    [switch]$TextMode,
    [switch]$DeleteAfterRead
)

$ErrorActionPreference = 'Continue'
. (Join-Path $PSScriptRoot 'sms_lib.ps1')

$sp = $null
try {
    $sp = Open-SmsPort -Com $Com
} catch {
    "OPEN_FAILED: $($_.Exception.Message)"
    exit 1
}

try {
    switch ($Action) {
        'status' {
            '=== MODEM STATUS ==='
            Get-SmsStatus $sp | Format-List
        }
        'send' {
            if (-not $To)  { $To = Read-Host '接收号码 / To number' }
            if (-not $Text) { $Text = Read-Host '短信内容 / Message text' }
            if (-not $To -or -not $Text) { 'ERROR: 号码和内容不能为空 / To and Text are required'; exit 1 }
            $r = Send-Sms -sp $sp -Number $To -Text $Text -Sca $Sca -TextMode:$TextMode
            if ($r.Success) { "OK: $($r.Message)" }
            else { "FAILED: $($r.Message)" }
        }
        'list' {
            '=== INBOX ==='
            $msgs = Get-SmsList $sp 'ALL'
            if (-not $msgs -or $msgs.Count -eq 0) { '(empty)' }
            else {
                $msgs | Select-Object Index, Stat, From, Time, Text | Format-Table -AutoSize -Wrap | Out-String -Width 300
            }
        }
        'read' {
            if ($Index -le 0) { 'ERROR: -Index is required'; exit 1 }
            $m = Read-Sms $sp $Index
            if ($null -eq $m) { "NO MESSAGE AT INDEX $Index" }
            else {
                "INDEX : $($m.Index)"
                "STATUS: $($m.Stat)"
                "FROM  : $($m.From)"
                "TIME  : $($m.Time)"
                "TEXT  : $($m.Text)"
                "PDU   : $($m.Pdu)"
            }
        }
        'delete' {
            if ($Index -le 0) { 'ERROR: -Index is required'; exit 1 }
            $r = Remove-Sms $sp $Index
            "DELETE $Index => $($r -replace "`r|`n", ' ')"
        }
        'monitor' {
            "Monitoring new SMS on $Com for $Seconds seconds (Ctrl+C to stop)..."
            $null = Invoke-At $sp 'AT+CNMI=2,1,0,0,1' 1500
            $buf = ''
            $start = Get-Date
            while (((Get-Date) - $start).TotalSeconds -lt $Seconds) {
                Start-Sleep -Milliseconds 200
                try { $buf += $sp.ReadExisting() } catch { }
                $matches2 = [regex]::Matches($buf, '\+CMTI:\s*"SM",(\d+)')
                if ($matches2.Count -gt 0) {
                    foreach ($m in $matches2) {
                        $idx = [int]$m.Groups[1].Value
                        $msg = Read-Sms $sp $idx
                        $stamp = Get-Date -Format 'HH:mm:ss'
                        if ($null -ne $msg) {
                            "[$stamp] NEW index=$idx from=$($msg.From) time=$($msg.Time)"
                            "         $($msg.Text)"
                        } else {
                            "[$stamp] NEW index=$idx (read failed)"
                        }
                        if ($DeleteAfterRead) { $null = Remove-Sms $sp $idx }
                    }
                    $buf = ''
                }
                if ($buf.Length -gt 8192) { $buf = $buf.Substring($buf.Length - 4096) }
            }
            'Monitor finished.'
        }
    }
} finally {
    Close-SmsPort $sp
}
