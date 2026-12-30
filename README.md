# TDTECH MT5711_CN USB 短信与 AT 工具

简体中文 | [English](README_EN.md)

针对 **TDTECH / 鼎桥 MT5711_CN 5G RedCap USB 数据卡**（USB `VID_3466:PID_3301`，PC UI 接口 `MI_03`）的 Windows 串口工具包。通过 AT 指令实现 **短信收发（支持中文 PDU/UCS2）**、信号与版本查询，**与 RNDIS 上网互不干扰**。

> 本工具不修改模组固件，不绕过运营商或云控策略，仅使用模组标准 AT 接口。

---

## 1. 适用设备

| 项目 | 值 |
|---|---|
| 设备名 | TDTECH Connect（USB\VID_3466&PID_3301） |
| 模组 | MT5711_CN（固件示例 `V100R001C00B119`，软件 `2.1.9.1(H2150SP1C00)`） |
| AT 通道 | `TDTECH Connect - PC UI Interface (Interface 3)`，USB Class_ff / SubClass_06 / Prot_12 |
| 其他接口 | MI_00 = RNDIS 网卡，MI_02/04/05 = Application / Serial / GPS |
| 系统 | Windows 10 / 11（PowerShell 5.1，无需安装额外运行库） |

其他同 `VID_3466:PID_3301` 的鼎桥/MT571x 数据卡通常也可使用，但请自行核对 AT 命令支持情况。

---

## 2. 目录结构

```
.
├── SMS工具菜单.bat        # 双击即用的中文/英文数字菜单（推荐入口）
├── sms.ps1                # 命令行短信工具
├── sms_gui.ps1            # WinForms 图形界面
├── sms_lib.ps1            # 核心库：AT 通信 + PDU 编解码
├── sms_probe.ps1          # 探测模组支持的短信命令
├── at_query.ps1           # 一键读取固件版本、信号、SIM、网络状态
├── at_diag.ps1            # 串口诊断（波特率/DTR）
├── at_extra.ps1           # 补充 SIM/网络查询
├── install_driver.bat     # 一键安装 WHQL 签名驱动（需管理员）
├── zadig.ini              # Zadig 预置配置（备用驱动方案）
├── driver_x64/            # 已签名的 64 位 USB 串口/网卡驱动
├── fetch_tools.ps1        # 从官方站下载并校验 PuTTY / Zadig
├── NOTICE.md              # 第三方驱动来源与许可声明
├── SHA256SUMS.txt         # 文件校验值
└── README.md
```

---

## 3. 安装指南（三步）

### 第 1 步：安装驱动，让 PC UI 口出现 COMx

**方法 A（推荐）：使用仓库内已签名的 WHQL 驱动**

1. 把 USB 数据卡插到电脑上。
2. 右键 `install_driver.bat` → **以管理员身份运行**。
3. 打开「设备管理器 → 端口 (COM 和 LPT)」，确认出现：
   `TDTECH Connect - PC UI Interface (Interface 3) (COMx)`
   记住这个 `COMx` 编号（例如 `COM6`）；工具默认会自动检测，无需手动指定。

> 驱动文件带 `Microsoft Windows Hardware Compatibility Publisher` WHQL 有效签名，仅适用于 64 位 Windows。

**方法 B（备用）：用 Zadig 安装 USB Serial (CDC)**

若方法 A 后仍无 COM 口：

1. 运行 `fetch_tools.ps1` 获取官方 Zadig 2.9，或自行从 https://zadig.akeo.ie/ 下载。
2. 以管理员身份运行 Zadig，勾选 `Options → List All Devices`。
3. 下拉框选择 `TDTECH Connect - PC UI Interface (Interface 3)`，确认 USB ID `3466:3301`、`MI=03`。
   **不要选 MI_00（RNDIS 网卡）**。
4. 驱动框选 `USB Serial (CDC)`，点 **Install Driver / Replace Driver**，等待完成（期间别拔 USB）。
5. 检查设备管理器出现 `COMx`。

### 第 2 步：验证 AT 通道

在解压目录下打开 PowerShell，执行：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File at_query.ps1
```

应能看到 `ATI`、`AT+CGMI`、`AT+CGMM`、`AT+CGMR` 返回模组信息。
若提示 `NO_PCUI_COM_PORT_FOUND`，回到第 1 步。

> **关键细节**：本模组的 CDC 串口必须在打开后先拉低再拉高 DTR 才会响应，脚本已内置该唤醒流程；自行用串口工具时也需要 DTR 复位。波特率对 CDC 口不敏感，115200 / 9600 均可。

### 第 3 步：使用

**最简单：双击 `SMS工具菜单.bat`**

```
1. Status       查看 SIM / 信号 / 运营商 / 短信中心
2. Send SMS     交互式输入号码和内容（支持中文）
3. Inbox list   收件箱列表
4. Read         读取指定序号短信
5. Delete       删除指定序号短信
6. Monitor      实时监控新短信
7. GUI          启动图形界面
0. Exit         退出
```

**命令行方式**

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File sms.ps1 status
powershell -NoProfile -ExecutionPolicy Bypass -File sms.ps1 send -To 13800138000 -Text "你好"
powershell -NoProfile -ExecutionPolicy Bypass -File sms.ps1 send -To +8613800138000 -Text "中文短信" -Sca +8613800100500
powershell -NoProfile -ExecutionPolicy Bypass -File sms.ps1 list
powershell -NoProfile -ExecutionPolicy Bypass -File sms.ps1 read -Index 3
powershell -NoProfile -ExecutionPolicy Bypass -File sms.ps1 delete -Index 3
powershell -NoProfile -ExecutionPolicy Bypass -File sms.ps1 monitor -Seconds 120
```

如果自动检测选错了端口，可用 `-Com COM6` 显式指定。

---

## 4. 常见问题

| 现象 | 原因 / 处理 |
|---|---|
| 没有 COMx | 未装驱动；重跑 `install_driver.bat`（管理员）或按方法 B 用 Zadig 选 `USB Serial (CDC)` |
| `+CME ERROR: 10` / `NOSERVICE` | **未检测到 SIM 卡**或卡座接触不良；不是驱动问题。插卡后重跑 `at_query.ps1` |
| 串口工具连上但 AT 无回显 | 缺少 DTR 复位；打开串口后把 DTR 由低拉高，或直接用本仓库脚本 |
| 发短信报 `CMS ERROR` | 先跑 `status` 确认短信中心号（SMSC），再在 `send` 时加 `-Sca +86...` |
| 中文乱码 | 菜单 bat 刻意使用纯 ASCII；中文交互在 PowerShell 内完成，脚本文件为 UTF-8 BOM，勿改存为无 BOM |
| 单条中文长度 | UCS2 编码约 70 个汉字/字符；超长内容请拆成多条发送 |

---

## 5. 第三方工具（不包含在本仓库）

为避免再分发第三方可执行文件，以下工具需在需要时从官方渠道获取：

- **PuTTY 0.85**：https://the.earth.li/~sgtatham/putty/latest/w64/putty.exe
  校验：`sha256sums` 于 https://the.earth.li/~sgtatham/putty/latest/sha256sums
  串口参数：`115200, 8N1`，无流控；打开后需 DTR 拉高唤醒。
- **Zadig 2.9**：https://github.com/pbatard/libwdi/releases/download/v1.5.1/zadig-2.9.exe
  签名：Akeo Consulting。

运行 `powershell -NoProfile -ExecutionPolicy Bypass -File fetch_tools.ps1` 可自动下载并校验这两个文件到 `./third_party/`。

---

## 6. 许可与免责声明

- 本仓库中的 `.ps1` 脚本与 `.bat` 菜单为原创，采用 MIT 许可（见 `LICENSE`）。
- `driver_x64/` 中的驱动为第三方 WHQL 签名二进制，**不归属本仓库作者**，来源与许可见 `NOTICE.md`。再分发前请自行确认是否符合原厂商条款与当地法规；建议优先作为私人备份使用。
- 使用本工具可能受运营商服务协议与设备保修条款约束，请自行评估风险。作者不对设备损坏、数据丢失或合规后果承担责任。

校验所有仓库文件：

```powershell
Get-Content SHA256SUMS.txt | ForEach-Object {
    $h,$f = $_ -split '\s+',2
    $a = (Get-FileHash $f -Algorithm SHA256).Hash.ToLower()
    if ($a -eq $h.ToLower()) { "OK   $f" } else { "FAIL $f" }
}
```
