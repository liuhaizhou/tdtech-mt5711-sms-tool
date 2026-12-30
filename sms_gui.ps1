Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$ErrorActionPreference = 'Continue'
. (Join-Path $PSScriptRoot 'sms_lib.ps1')

$form = New-Object System.Windows.Forms.Form
$form.Text = 'TDTECH MT5711_CN 短信工具'
$form.Size = New-Object System.Drawing.Size(680, 620)
$form.StartPosition = 'CenterScreen'
$form.Font = New-Object System.Drawing.Font('Microsoft YaHei', 9)

# ---------- Status group ----------
$gbStatus = New-Object System.Windows.Forms.GroupBox
$gbStatus.Text = '状态'
$gbStatus.Location = New-Object System.Drawing.Point(12, 12)
$gbStatus.Size = New-Object System.Drawing.Size(640, 110)
$form.Controls.Add($gbStatus)

$btnStatus = New-Object System.Windows.Forms.Button
$btnStatus.Text = '刷新状态'
$btnStatus.Location = New-Object System.Drawing.Point(12, 24)
$btnStatus.Size = New-Object System.Drawing.Size(90, 28)
$gbStatus.Controls.Add($btnStatus)

$lblStatus = New-Object System.Windows.Forms.Label
$lblStatus.Location = New-Object System.Drawing.Point(115, 22)
$lblStatus.Size = New-Object System.Drawing.Size(510, 78)
$lblStatus.Text = '点"刷新状态"查看 SIM / 信号 / 运营商 / 短信中心'
$gbStatus.Controls.Add($lblStatus)

# ---------- Send group ----------
$gbSend = New-Object System.Windows.Forms.GroupBox
$gbSend.Text = '发送短信'
$gbSend.Location = New-Object System.Drawing.Point(12, 132)
$gbSend.Size = New-Object System.Drawing.Size(640, 130)
$form.Controls.Add($gbSend)

$lblTo = New-Object System.Windows.Forms.Label
$lblTo.Text = '接收号码:'
$lblTo.Location = New-Object System.Drawing.Point(12, 26)
$lblTo.Size = New-Object System.Drawing.Size(70, 20)
$gbSend.Controls.Add($lblTo)

$txtTo = New-Object System.Windows.Forms.TextBox
$txtTo.Location = New-Object System.Drawing.Point(85, 23)
$txtTo.Size = New-Object System.Drawing.Size(200, 22)
$gbSend.Controls.Add($txtTo)

$lblSca = New-Object System.Windows.Forms.Label
$lblSca.Text = '短信中心(可空):'
$lblSca.Location = New-Object System.Drawing.Point(300, 26)
$lblSca.Size = New-Object System.Drawing.Size(110, 20)
$gbSend.Controls.Add($lblSca)

$txtSca = New-Object System.Windows.Forms.TextBox
$txtSca.Location = New-Object System.Drawing.Point(415, 23)
$txtSca.Size = New-Object System.Drawing.Size(210, 22)
$gbSend.Controls.Add($txtSca)

$lblMsg = New-Object System.Windows.Forms.Label
$lblMsg.Text = '内容:'
$lblMsg.Location = New-Object System.Drawing.Point(12, 58)
$lblMsg.Size = New-Object System.Drawing.Size(70, 20)
$gbSend.Controls.Add($lblMsg)

$txtMsg = New-Object System.Windows.Forms.TextBox
$txtMsg.Location = New-Object System.Drawing.Point(85, 55)
$txtMsg.Size = New-Object System.Drawing.Size(540, 40)
$txtMsg.Multiline = $true
$gbSend.Controls.Add($txtMsg)

$btnSend = New-Object System.Windows.Forms.Button
$btnSend.Text = '发送'
$btnSend.Location = New-Object System.Drawing.Point(85, 100)
$btnSend.Size = New-Object System.Drawing.Size(90, 26)
$gbSend.Controls.Add($btnSend)

$lblSendResult = New-Object System.Windows.Forms.Label
$lblSendResult.Location = New-Object System.Drawing.Point(190, 102)
$lblSendResult.Size = New-Object System.Drawing.Size(435, 24)
$lblSendResult.ForeColor = [System.Drawing.Color]::FromArgb(0, 120, 0)
$gbSend.Controls.Add($lblSendResult)

# ---------- Inbox group ----------
$gbInbox = New-Object System.Windows.Forms.GroupBox
$gbInbox.Text = '收件箱'
$gbInbox.Location = New-Object System.Drawing.Point(12, 272)
$gbInbox.Size = New-Object System.Drawing.Size(640, 320)
$form.Controls.Add($gbInbox)

$btnRefresh = New-Object System.Windows.Forms.Button
$btnRefresh.Text = '刷新收件箱'
$btnRefresh.Location = New-Object System.Drawing.Point(12, 24)
$btnRefresh.Size = New-Object System.Drawing.Size(100, 26)
$gbInbox.Controls.Add($btnRefresh)

$btnRead = New-Object System.Windows.Forms.Button
$btnRead.Text = '读取选中'
$btnRead.Location = New-Object System.Drawing.Point(122, 24)
$btnRead.Size = New-Object System.Drawing.Size(90, 26)
$gbInbox.Controls.Add($btnRead)

$btnDelete = New-Object System.Windows.Forms.Button
$btnDelete.Text = '删除选中'
$btnDelete.Location = New-Object System.Drawing.Point(222, 24)
$btnDelete.Size = New-Object System.Drawing.Size(90, 26)
$gbInbox.Controls.Add($btnDelete)

$listInbox = New-Object System.Windows.Forms.ListBox
$listInbox.Location = New-Object System.Drawing.Point(12, 58)
$listInbox.Size = New-Object System.Drawing.Size(300, 248)
$gbInbox.Controls.Add($listInbox)

$txtDetail = New-Object System.Windows.Forms.TextBox
$txtDetail.Location = New-Object System.Drawing.Point(325, 58)
$txtDetail.Size = New-Object System.Drawing.Size(300, 248)
$txtDetail.Multiline = $true
$txtDetail.ReadOnly = $true
$txtDetail.ScrollBars = 'Vertical'
$gbInbox.Controls.Add($txtDetail)

# ---------- Helpers ----------
function Run-WithPort {
    param([scriptblock]$Fn)
    $sp = $null
    try {
        $sp = Open-SmsPort -Com 'AUTO'
        return & $Fn $sp
    } catch {
        return "ERROR: $($_.Exception.Message)"
    } finally {
        Close-SmsPort $sp
    }
}

$script:CurrentMsgs = @()

function Refresh-Inbox {
    $btnRefresh.Enabled = $false
    $listInbox.Items.Clear()
    $txtDetail.Text = '读取中...'
    $msgs = Run-WithPort { param($sp) Get-SmsList $sp 'ALL' }
    $script:CurrentMsgs = $msgs
    if (-not $msgs -or $msgs.Count -eq 0) {
        $listInbox.Items.Add('(空 或 无SIM卡)')
        $txtDetail.Text = '收件箱为空。若未插 SIM 卡，请先插入 SIM 卡。'
    } else {
        foreach ($m in $msgs) {
            $preview = if ($m.Text.Length -gt 24) { $m.Text.Substring(0, 24) + '...' } else { $m.Text }
            $listInbox.Items.Add("[$($m.Index)] $($m.From) $preview")
        }
        $txtDetail.Text = "共 $($msgs.Count) 条。选中一条后点`"读取选中`"。"
    }
    $btnRefresh.Enabled = $true
}

# ---------- Event handlers ----------
$btnStatus.Add_Click({
    $lblStatus.Text = '读取中...'
    $r = Run-WithPort { param($sp) Get-SmsStatus $sp }
    $lines = @()
    foreach ($k in $r.Keys) { $lines += "$k : $($r[$k])" }
    $lblStatus.Text = ($lines -join "`n")
})

$btnSend.Add_Click({
    $to = $txtTo.Text.Trim()
    $msg = $txtMsg.Text
    $sca = $txtSca.Text.Trim()
    if (-not $to -or -not $msg) {
        $lblSendResult.Text = '请填写号码和内容'
        $lblSendResult.ForeColor = [System.Drawing.Color]::Red
        return
    }
    $btnSend.Enabled = $false
    $lblSendResult.Text = '发送中...'
    $lblSendResult.ForeColor = [System.Drawing.Color]::FromArgb(0, 120, 0)
    $r = Run-WithPort { param($sp) Send-Sms -sp $sp -Number $to -Text $msg -Sca $sca }
    if ($r.Success) {
        $lblSendResult.Text = "已发送 $($r.Message)"
        $lblSendResult.ForeColor = [System.Drawing.Color]::FromArgb(0, 120, 0)
    } else {
        $lblSendResult.Text = "失败: $($r.Message)"
        $lblSendResult.ForeColor = [System.Drawing.Color]::Red
    }
    $btnSend.Enabled = $true
})

$btnRefresh.Add_Click({ Refresh-Inbox })

$btnRead.Add_Click({
    $idx = $listInbox.SelectedIndex
    if ($idx -lt 0 -or $idx -ge $script:CurrentMsgs.Count) {
        $txtDetail.Text = '请先选择一条短信'
        return
    }
    $realIndex = $script:CurrentMsgs[$idx].Index
    $m = Run-WithPort { param($sp) Read-Sms $sp $realIndex }
    if ($null -eq $m) { $txtDetail.Text = "读取失败 (序号 $realIndex)" }
    else {
        $txtDetail.Text = "序号 : $($m.Index)`r`n状态 : $($m.Stat)`r`n发件 : $($m.From)`r`n时间 : $($m.Time)`r`n`r`n内容:`r`n$($m.Text)`r`n`r`nPDU: $($m.Pdu)"
    }
})

$btnDelete.Add_Click({
    $idx = $listInbox.SelectedIndex
    if ($idx -lt 0 -or $idx -ge $script:CurrentMsgs.Count) {
        $txtDetail.Text = '请先选择一条短信'
        return
    }
    $realIndex = $script:CurrentMsgs[$idx].Index
    $confirm = [System.Windows.Forms.MessageBox]::Show("确定删除序号 $realIndex 的短信?", '确认', 'YesNo')
    if ($confirm -eq 'Yes') {
        $r = Run-WithPort { param($sp) Remove-Sms $sp $realIndex }
        $txtDetail.Text = "删除结果: $($r -replace "`r|`n", ' ')"
        Refresh-Inbox
    }
})

# Initial load
Refresh-Inbox

[System.Windows.Forms.Application]::Run($form)
