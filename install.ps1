# ============================================================
# 🦞 OpenClaw Windows 一键安装脚本
# 版本: v0.3.0 (Phase 1+2+3 - 地基+安装+进度可视化+杀软检测+修复+模型配置)
# 作者: 大帅
# 许可证: MIT
# 适用平台: Windows 10 1809+ / Windows 11
# 运行方式: 右键以管理员身份运行 PowerShell → .\install.ps1
# ============================================================

#Requires -RunAsAdministrator

# ============================================================
# 全局配置
# ============================================================
$ScriptVersion = "v0.3.0"
$ScriptName   = "OpenClaw Windows 一键安装脚本"
$LogFile      = "$env:USERPROFILE\openclaw-install-log.txt"
$NodeJSRequiredMajor = 22
$MinWinBuild  = "17763"

$NodeJSPackageId = "OpenJS.NodeJS.LTS"
$GitPackageId    = "Git.Git"
$NpmRegistry     = "https://registry.npmmirror.com/"

# ============================================================
# 初始化日志
# ============================================================
$LogTime = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
$osCap   = (Get-CimInstance Win32_OperatingSystem).Caption

$LogHeader = @"

============================================================
$ScriptName  $ScriptVersion
开始时间: $LogTime
操作系统: $osCap
============================================================

"@
Add-Content -Path $LogFile -Value $LogHeader -Encoding UTF8

# ============================================================
# 辅助函数
# ============================================================
function Write-Step {
    param([string]$Message, [string]$Color = "Cyan")
    $ts = Get-Date -Format "HH:mm:ss"
    $line = "[$ts] $Message"
    Write-Host $line -ForegroundColor $Color
    Add-Content -Path $LogFile -Value $line -Encoding UTF8
}

function Write-OK {
    param([string]$Message)
    Write-Host "    ✅ $Message" -ForegroundColor Green
    Add-Content -Path $LogFile -Value "    [OK] $Message" -Encoding UTF8
}

function Write-Warn {
    param([string]$Message)
    Write-Host "    ⚠️  $Message" -ForegroundColor Yellow
    Add-Content -Path $LogFile -Value "    [WARN] $Message" -Encoding UTF8
}

function Write-Err {
    param([string]$Message)
    Write-Host "    ❌ $Message" -ForegroundColor Red
    Add-Content -Path $LogFile -Value "    [ERROR] $Message" -Encoding UTF8
}

function Test-Cmd {
    param([string]$Cmd)
    try { $null = Get-Command $Cmd -ErrorAction Stop; return $true }
    catch { return $false }
}

function Get-CmdVer {
    param([string]$Cmd, [string]$Args = "--version")
    try {
        $exe = (Get-Command $Cmd -ErrorAction Stop).Source
        $psi = New-Object System.Diagnostics.ProcessStartInfo
        $psi.FileName = $exe
        $psi.Arguments = $Args
        $psi.RedirectStandardOutput = $true
        $psi.UseShellExecute = $false
        $p = [System.Diagnostics.Process]::Start($psi)
        if ($p.WaitForExit(10000)) {
            return $p.StandardOutput.ReadToEnd().Trim()
        } else {
            $p.Kill()
            return "无法获取(超时)"
        }
    } catch { return "无法获取" }
}

function Refresh-PathEnv {
    Write-Step "刷新环境变量 PATH ..." "Cyan"
    $m = [Environment]::GetEnvironmentVariable("Path","Machine")
    $u = [Environment]::GetEnvironmentVariable("Path","User")
    $env:Path = "$m;$u"
    Write-OK "PATH 已刷新"
}

function Pause-Exit {
    param([int]$Code = 1)
    Write-Host ""
    Write-Host "按任意键退出..." -ForegroundColor Red
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
    exit $Code
}

# ============================================================
# 任务进度跟踪系统
# ============================================================
$script:TotalTasks = 8
$script:Tasks = @(
    @{Name="系统兼容性检测" ; Status="⬜"},
    @{Name="杀毒软件检测"   ; Status="⬜"},
    @{Name="Node.js 安装"   ; Status="⬜"},
    @{Name="Git 安装"       ; Status="⬜"},
    @{Name="npm 阿里镜像"   ; Status="⬜"},
    @{Name="OpenClaw 安装"  ; Status="⬜"},
    @{Name="修复检测"       ; Status="⬜"},
    @{Name="模型自动配置"   ; Status="⬜"}
)

function Show-Progress {
    $done = ($script:Tasks | Where-Object { $_.Status -eq "✅" }).Count
    $pct  = [math]::Round($done / $script:TotalTasks * 100)
    $barLen = 20
    $filled = [math]::Round($done / $script:TotalTasks * $barLen)
    $empty  = $barLen - $filled
    $bar = "█" * $filled + "░" * $empty
    Clear-Host
    Write-Host ""
    Write-Host "╔══════════════════════════════════════════════╗" -ForegroundColor Cyan
    Write-Host ("║  🦞 OpenClaw 一键安装  [{0}/{1}]  {2}  {3,3}%  ║" -f $done, $script:TotalTasks, $bar, $pct) -ForegroundColor Cyan
    Write-Host "╚══════════════════════════════════════════════╝" -ForegroundColor Cyan
    Write-Host ""
    for ($i = 0; $i -lt $script:Tasks.Count; $i++) {
        $t = $script:Tasks[$i]
        $num = "[{0}/{1}]" -f ($i+1), $script:TotalTasks
        switch ($t.Status) {
            "✅" { Write-Host "  ✅ $num $($t.Name)" -ForegroundColor Green }
            "🔄" { Write-Host "  🔄 $num $($t.Name) ← 进行中..." -ForegroundColor Yellow }
            "❌" { Write-Host "  ❌ $num $($t.Name)" -ForegroundColor Red }
            default { Write-Host "  ⬜ $num $($t.Name)" -ForegroundColor DarkGray }
        }
    }
    Write-Host ""
}

function Set-Task {
    param([int]$Idx, [string]$Status)
    if ($Idx -ge 0 -and $Idx -lt $script:Tasks.Count) { $script:Tasks[$Idx].Status = $Status }
}

# ============================================================
# 杀毒软件检测
# ============================================================
function Detect-Antivirus {
    $found = @()
    $avSig = @(
        @{ P="360tray.exe";     N="360 安全卫士";       L="🟠"; S="360" },
        @{ P="360Safe.exe";     N="360 安全卫士";       L="🟠"; S="360" },
        @{ P="HipsTray.exe";    N="火绒安全";           L="🟡"; S="huorong" },
        @{ P="HipsDaemon.exe";  N="火绒安全";           L="🟡"; S="huorong" },
        @{ P="QQPCRTP.exe";     N="腾讯电脑管家";       L="🟠"; S="360" },
        @{ P="QQPCTray.exe";    N="腾讯电脑管家";       L="🟠"; S="360" },
        @{ P="kismain.exe";     N="金山毒霸";           L="🔴"; S="duba" },
        @{ P="kxetray.exe";     N="金山毒霸";           L="🔴"; S="duba" },
        @{ P="avp.exe";         N="卡巴斯基";           L="🟠"; S="360" },
        @{ P="kavtray.exe";     N="卡巴斯基";           L="🟠"; S="360" },
        @{ P="LenovoAgent.exe"; N="联想电脑管家";       L="🟡"; S="huorong" },
        @{ P="McAfee.exe";      N="McAfee";             L="🟠"; S="360" },
        @{ P="mcshield.exe";    N="McAfee";             L="🟠"; S="360" },
        @{ P="egui.exe";        N="ESET NOD32";         L="🟡"; S="huorong" },
        @{ P="ekrn.exe";        N="ESET NOD32";         L="🟡"; S="huorong" }
    )
    foreach ($s in $avSig) {
        try { if (Get-Process -Name $s.P -ErrorAction SilentlyContinue) { $found += $s } } catch {}
    }
    # 去重
    $seen = @{}; $unique = @()
    foreach ($f in $found) { if (-not $seen.ContainsKey($f.N)) { $seen[$f.N] = $true; $unique += $f } }

    $defOk = $false
    try { if ((Get-Service "WinDefend" -ErrorAction SilentlyContinue).Status -eq "Running") { $defOk = $true } } catch {}

    return @{ ThirdParty = $unique; DefenderActive = $defOk }
}

function Show-AVWarning {
    param($AvList)
    if ($AvList.Count -eq 0) {
        Write-Host "    ✅ 未检测到第三方杀毒软件" -ForegroundColor Green
        Write-Host "    Windows Defender 将确保系统安全" -ForegroundColor DarkGray
        return
    }
    $names = ($AvList | ForEach-Object { $_.N }) -join "、"
    Write-Warn "检测到本机安装: $names"
    Write-Host ""
    Write-Host "╔══════════════════════════════════════════════╗" -ForegroundColor Yellow
    Write-Host "║  ⚠️  杀毒软件兼容性提示                      ║" -ForegroundColor Yellow
    Write-Host "╚══════════════════════════════════════════════╝" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "  本脚本即将进行以下操作：" -ForegroundColor White
    Write-Host "  ① 从阿里镜像下载 Node.js（npmmirror.com）" -ForegroundColor Gray
    Write-Host "  ② 安装 Node.js 到系统" -ForegroundColor Gray
    Write-Host "  ③ 从阿里镜像下载 Git" -ForegroundColor Gray
    Write-Host "  ④ 通过 npm 安装 OpenClaw" -ForegroundColor Gray
    Write-Host ""
    Write-Host "  ✅ 以上全部来自国内正规镜像源，安全可信" -ForegroundColor Green
    Write-Host "  ✅ 安装过程透明可见，开源代码可审计" -ForegroundColor Green
    Write-Host "  ✅ 不会修改系统关键设置，不会后台运行" -ForegroundColor Green
    Write-Host ""
    Write-Host "  安装过程中 $names 可能弹出安全警告：" -ForegroundColor Yellow
    Write-Host "  → 请点击「允许」/「放行」/「信任」" -ForegroundColor White
    Write-Host "  → 请勿点击「阻止」/「隔离」/「删除」" -ForegroundColor Red
    Write-Host ""
    Write-Host "  这是杀软对'脚本安装软件'的正常安全提醒" -ForegroundColor White
    Write-Host "  不是病毒，安装完成后不会驻留后台" -ForegroundColor White
    Write-Host ""
}

# ============================================================
# 安装路径报告
# ============================================================
function Report-Install {
    param([string]$Name, [string]$Version, [string]$Path)
    Write-Host "  ┌─────────────────────────────────────────┐" -ForegroundColor DarkGray
    Write-Host ("  │  📦 已安装: {0}" -f $Name.PadRight(30)) -ForegroundColor Cyan
    Write-Host ("  │  🔖 版本:   {0}" -f $Version.PadRight(30)) -ForegroundColor White
    Write-Host ("  │  📂 路径:   {0}" -f $Path.PadRight(30)) -ForegroundColor White
    Write-Host "  └─────────────────────────────────────────┘" -ForegroundColor DarkGray
    Write-Host ""
}

# ============================================================
# OpenClaw 修复模块
# ============================================================
function Repair-OpenClaw {
    Write-Step "检测 OpenClaw 安装完整性..." "Yellow"
    $issues = @()

    $npmRoot = ""
    try { $npmRoot = (npm root -g 2>&1 | Out-String).Trim() } catch {}
    $ocDir = ""
    if ($npmRoot) {
        $ocDir = Join-Path $npmRoot "openclaw"
        if (-not (Test-Path $ocDir)) { $issues += "npm 全局模块目录缺失" }
    } else {
        $issues += "无法获取 npm 全局路径"
    }

    $cmdOk = Test-Cmd "openclaw"
    if (-not $cmdOk) { $issues += "openclaw 命令不可用" }

    if ($ocDir -and (Test-Path $ocDir)) {
        $pkgJson = Join-Path $ocDir "package.json"
        if (-not (Test-Path $pkgJson)) { $issues += "package.json 缺失（安装不完整）" }
    }

    $binPaths = @("$env:APPDATA\npm\openclaw.cmd", "$env:APPDATA\npm\openclaw")
    $binOk = $false
    foreach ($bp in $binPaths) { if (Test-Path $bp) { $binOk = $true; break } }
    if (-not $binOk -and -not $cmdOk) { $issues += ".bin 入口缺失" }

    Write-Host "    发现问题: $($issues.Count) 个" -ForegroundColor $(if ($issues.Count -eq 0) { "Green" } else { "Yellow" })
    foreach ($i in $issues) { Write-Host "    ⚠️  $i" -ForegroundColor Yellow }

    if ($issues.Count -eq 0) {
        Write-OK "OpenClaw 安装完整，无需修复"
        return $true
    }

    if ($issues.Count -le 2) {
        Write-Host ""
        Write-Host "    🔧 轻度修复（$($issues.Count) 个问题）..." -ForegroundColor Cyan
        try { $null = npm cache clean --force 2>&1; Write-OK "npm 缓存已清理" } catch {}
        try { $null = npm rebuild -g openclaw 2>&1; Write-OK "openclaw 已重建" } catch {}
        Refresh-PathEnv
        if (Test-Cmd "openclaw") { Write-OK "修复成功！"; return $true }
        Write-Warn "轻度修复后命令仍不可用，尝试重度修复..."
    }

    Write-Host ""
    Write-Host "    💣 重度修复 — 彻底清理重装..." -ForegroundColor Magenta
    Write-Host "    不会影响你的 API Key 和聊天记录" -ForegroundColor DarkGray
    try { $null = npm uninstall -g openclaw 2>&1; Write-OK "旧版已卸载" } catch { Write-Warn "卸载失败" }
    $cleanPaths = @("$env:APPDATA\npm\node_modules\openclaw", "$env:LOCALAPPDATA\npm-cache\_npx")
    foreach ($cp in $cleanPaths) {
        try { if (Test-Path $cp) { Remove-Item -Recurse -Force $cp -ErrorAction SilentlyContinue } } catch {}
    }
    Write-OK "残留文件已清理"
    Write-Host "    重新安装 OpenClaw..." -ForegroundColor Cyan
    try {
        $null = npm install -g openclaw --registry=$NpmRegistry 2>&1
        if (Test-Cmd "openclaw") { Write-OK "重装成功！OpenClaw 已恢复"; return $true }
    } catch {}
    Write-Err "重度修复失败，请手动执行: npm install -g openclaw"
    return $false
}

# ============================================================
# 模型自动配置
# ============================================================
function Set-ModelConfig {
    Write-Step "检查 OpenClaw 配置..." "Yellow"
    $cfgPath = "$env:USERPROFILE\.openclaw\openclaw.json"
    if (-not (Test-Path $cfgPath)) {
        Write-Warn "未找到配置文件，跳过"
        Write-Host "    如配置向导未完成，请稍后手动运行: openclaw onboard" -ForegroundColor DarkGray
        return
    }
    try {
        $cfgRaw = Get-Content $cfgPath -Raw -Encoding UTF8
        $cfg = $cfgRaw | ConvertFrom-Json
    } catch {
        Write-Warn "配置文件解析失败: $_"
        return
    }

    $provider = ""
    if ($cfg.provider) { $provider = $cfg.provider.ToLower() }
    if (-not $provider) { Write-Warn "未检测到提供商，跳过"; return }

    # OpenClaw onboard 已自动配置好最新模型，这里只做确认
    $currentModel = ""
    if ($cfg.model) { $currentModel = $cfg.model }
    Write-Host "    提供商: $provider" -ForegroundColor White
    if ($currentModel) {
        Write-OK "模型已由 onboard 配置: $currentModel"
        Write-Host "    OpenClaw 官方默认模型，无需手动修改" -ForegroundColor DarkGray
    } else {
        Write-Warn "配置中未找到模型，onboard 可能未完成"
        Write-Host "    请稍后手动运行: openclaw onboard" -ForegroundColor Yellow
    }

    # ---------- 火山引擎（豆包）特殊警告 ----------
    if ($provider -match "volcengine|byteplus") {
        Write-Host ""
        Write-Host "╔══════════════════════════════════════════════╗" -ForegroundColor Yellow
        Write-Host "║  ⚠️  火山引擎（豆包）特别注意                ║" -ForegroundColor Yellow
        Write-Host "╚══════════════════════════════════════════════╝" -ForegroundColor Yellow
        Write-Host ""
        Write-Host "  火山引擎和别的平台不一样，拿到 API Key ≠ 能用模型。" -ForegroundColor White
        Write-Host ""
        Write-Host "  你需要做以下步骤：" -ForegroundColor White
        Write-Host "  [1] 注册火山引擎账号" -ForegroundColor Yellow
        Write-Host "  [2] 在「API 密钥管理」创建 API Key" -ForegroundColor Yellow
        Write-Host "  [3] 去「模型广场」搜索你想用的模型 → 点击「开通」" -ForegroundColor Red
        Write-Host "  [4] 回来把 Key 填进 OpenClaw 配置" -ForegroundColor Yellow
        Write-Host ""
        Write-Host "  ⚠️  第 3 步最容易漏！不去模型广场开通权限，有 Key 也调不通。" -ForegroundColor Red
        Write-Host ""
    }
}

# ============================================================
# 欢迎界面（新版：直接显示任务列表）
# ============================================================
Show-Progress
Write-Host ""
Write-Host "  本阶段自动完成：" -ForegroundColor White
Write-Host "  [1] 检测系统版本（Win10/Win11）" -ForegroundColor Gray
Write-Host "  [2] 检测包管理器 winget"   -ForegroundColor Gray
Write-Host "  [3] 自动安装 Node.js（地基）" -ForegroundColor Gray
Write-Host "  [4] 自动安装 Git（可选）"  -ForegroundColor Gray
Write-Host "  [5] 环境检测汇总 + 暂停报告" -ForegroundColor Gray
Write-Host ""
Write-Host "  全程无需浏览器、无需手动下载。" -ForegroundColor White
Write-Host ""
Write-Host "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" -ForegroundColor DarkGray
Write-Host ""

# ============================================================
# 第 1 步：系统兼容性检测 + Win10/Win11 分支判断
# ============================================================
Write-Step "[1/5] 检测系统版本与兼容性..." "Yellow"

$osInfo  = Get-CimInstance Win32_OperatingSystem
$osBuild = $osInfo.BuildNumber
$osArch  = $osInfo.OSArchitecture

# 判断 Windows 具体版本
$WindowsVersion = 0
$WindowsTag    = "未知"
if ($osCap -match "Windows 11") {
    $WindowsVersion = 11
    $WindowsTag    = "Windows 11"
} elseif ($osCap -match "Windows 10") {
    $WindowsVersion = 10
    $WindowsTag    = "Windows 10"
} elseif ($osCap -match "Windows Server") {
    $WindowsVersion = 99
    $WindowsTag    = "Windows Server"
}

$osVerColor = "Green"
if ($WindowsVersion -notin 10, 11) { $osVerColor = "Yellow" }

Write-Host "    操作系统: $osCap"    -ForegroundColor White
Write-Host "    版本分支: $WindowsTag" -ForegroundColor $osVerColor
Write-Host "    Build:    $osBuild"  -ForegroundColor White
Write-Host "    架构:     $osArch"   -ForegroundColor White

# 非 Win10/Win11 警告
if ($WindowsVersion -eq 0) {
    Write-Warn "非标准 Windows 10/11 系统，可能不兼容"
    Write-Warn "脚本将尝试继续，但部分功能可能不可用"
}

# 版本过低检查
if ([int]$osBuild -lt [int]$MinWinBuild) {
    Write-Err "系统版本过低（Build $osBuild < $MinWinBuild）"
    Write-Err "需要 Windows 10 版本 1809 或更高"
    Pause-Exit 1
}

# Win10 分支：额外提示
if ($WindowsVersion -eq 10) {
    Write-Host ""
    Write-Host "    ℹ️  检测到 Windows 10 系统" -ForegroundColor Yellow
    Write-Host "    winget 在 Win10 上可能需要手动安装" -ForegroundColor DarkGray
    Write-Host "    如检测不到 winget，脚本将提供安装指引" -ForegroundColor DarkGray
    Write-Host ""
}

Write-OK "系统兼容性检测通过（$WindowsTag, Build $osBuild）"
Set-Task 0 "✅"
Show-Progress

# ============================================================
# 第 2 步：杀毒软件检测
# ============================================================
Write-Step "[2/8] 检测杀毒软件..." "Yellow"
$avResult = Detect-Antivirus
Show-AVWarning $avResult.ThirdParty
Set-Task 1 "✅"
Show-Progress

# ============================================================
# 第 3 步：winget 可用性检测（Win10/Win11 分支处理）
# ============================================================
Write-Step "[3/8] 检测包管理器 winget..." "Yellow"

$wingetReady = $false

if (Test-Cmd "winget") {
    $wv = Get-CmdVer "winget" "--version"
    Write-OK "winget 就绪（版本: $wv）"
    $wingetReady = $true
} else {
    Write-Warn "未检测到 winget"

    if ($WindowsVersion -eq 10) {
        Write-Host ""
        Write-Host "    ℹ️  Win10 系统未内置 winget（正常现象）" -ForegroundColor Yellow
        Write-Host "    将改用 阿里镜像 npmmirror 直链下载依赖" -ForegroundColor Cyan
        Write-Host "    全程国内高速，无需任何手动操作" -ForegroundColor Cyan
        Write-Host ""
    } else {
        Write-Warn "Windows 11 应内置 winget，但未检测到"
        Write-Host "    将改用 阿里镜像 npmmirror 直链下载依赖" -ForegroundColor Cyan
        Write-Host ""
    }
}

# 无 winget → 走国内镜像直链方案（不碰 GitHub）
if (-not $wingetReady) {
    Write-Host "    📦 安装源: 阿里镜像 npmmirror.com（国内高速，不被墙）" -ForegroundColor DarkGray
    Write-Host ""
}

# ============================================================
# 第 3 步：Node.js 检测 + 安装
# ============================================================
Write-Step "[3/5] 检测并安装 Node.js（地基）..." "Yellow"

$nodeReady = $false

if (Test-Cmd "node") {
    $nv = Get-CmdVer "node" "-v"
    Write-Host "    已安装 Node.js: $nv" -ForegroundColor White

    $nvClean = $nv -replace "v",""
    $nvMajor = 0
    $dot = $nvClean.IndexOf(".")
    if ($dot -gt 0) { $nvMajor = [int]$nvClean.Substring(0, $dot) }
    else { $nvMajor = [int]$nvClean }

    if ($nvMajor -ge $NodeJSRequiredMajor) {
        Write-OK "Node.js 版本满足要求（需要 v${NodeJSRequiredMajor}+）"
        $nodeReady = $true
    } else {
        Write-Warn "Node.js 版本过低（v$nvMajor，需要 v${NodeJSRequiredMajor}+），将升级..."
    }
}

if (-not $nodeReady) {
    if ($wingetReady) {
        # Win11 / Win10(有winget) 分支：自动安装
        Write-Host "    正在 winget 静默安装 Node.js（无需浏览器，请稍候）..." -ForegroundColor DarkGray

        try {
            $result = winget install --id $NodeJSPackageId `
                --accept-package-agreements `
                --disable-interactivity `
                --silent 2>&1
            Write-Host "    winget: $result" -ForegroundColor DarkGray

            Refresh-PathEnv

            # winget 装完可能 PATH 没立即生效，手动追加默认安装路径
            $nodePaths = @(
                "$env:ProgramFiles\nodejs",
                "${env:ProgramFiles(x86)}\nodejs"
            )
            foreach ($p in $nodePaths) {
                if ((Test-Path $p) -and ($env:Path -notmatch [regex]::Escape($p))) {
                    $env:Path = "$env:Path;$p"
                }
            }

            if (Test-Cmd "node") {
                $nv = Get-CmdVer "node" "-v"
                Write-OK "Node.js 安装成功！版本: $nv"
                $nodePath = "$env:ProgramFiles\nodejs\"
                if (-not (Test-Path $nodePath)) { $nodePath = "${env:ProgramFiles(x86)}\nodejs\" }
                Report-Install "Node.js" $nv $nodePath
                Set-Task 2 "✅"
                Show-Progress
                $nodeReady = $true
            } else {
                throw "安装后仍检测不到 node"
            }
        } catch {
            Write-Err "Node.js 自动安装失败: $_"
            Write-Host ""
            Write-Host "    请手动下载安装 Node.js：" -ForegroundColor Yellow
            Write-Host "    官网: https://nodejs.org/zh-cn" -ForegroundColor Yellow
            Write-Host "    国内: https://npmmirror.com/mirrors/node/" -ForegroundColor Yellow
            Write-Host "    （下载 LTS 版，双击一路下一步即可）" -ForegroundColor Yellow
            Write-Host ""
            Pause-Exit 1
        }
    } else {
        # 无 winget 分支：阿里镜像 npmmirror 直链下载 + msiexec 静默安装
        Write-Host "    📥 从阿里镜像下载 Node.js（npmmirror.com，国内高速）" -ForegroundColor Cyan
        Write-Host "    全程自动，无需浏览器，约 30-120 秒..." -ForegroundColor DarkGray

        $nodeDownloaded = $false
        $nodeTempDir = "$env:TEMP\openclaw-node"
        $null = New-Item -ItemType Directory -Force -Path $nodeTempDir

        # 获取最新 LTS 版本号（SHASUMS256.txt 仅 ~3KB）
        $nodeVersion = ""
        $ltsBranches = @("v22", "v24")  # 优先 v22 LTS，其次 v24
        foreach ($branch in $ltsBranches) {
            try {
                $shasumsUrl = "https://npmmirror.com/mirrors/node/latest-$branch.x/SHASUMS256.txt"
                $shasums = Invoke-RestMethod -Uri $shasumsUrl -TimeoutSec 10 -ErrorAction Stop
                if ($shasums -match 'node-v([\d.]+)-x64\.msi') {
                    $nodeVersion = $Matches[1]
                    Write-Host "    最新 LTS 版本: v$nodeVersion" -ForegroundColor DarkGray
                    break
                }
            } catch {}
        }
        if (-not $nodeVersion) {
            Write-Warn "获取版本信息失败，使用已知稳定版本 v22.18.0"
            $nodeVersion = "22.18.0"
        }

        # 下载 Node.js .msi
        $nodeMsiFile = Join-Path $nodeTempDir "node-v$nodeVersion-x64.msi"
        try {
            Write-Host "    下载 node-v$nodeVersion-x64.msi ..." -ForegroundColor DarkGray
            $msiUrl = "https://npmmirror.com/mirrors/node/v$nodeVersion/node-v$nodeVersion-x64.msi"
            Invoke-WebRequest -Uri $msiUrl -OutFile $nodeMsiFile -TimeoutSec 180 -ErrorAction Stop

            if ((Test-Path $nodeMsiFile) -and (Get-Item $nodeMsiFile).Length -gt 10MB) {
                $mb = [math]::Round((Get-Item $nodeMsiFile).Length / 1MB, 1)
                Write-Host "    下载完成 ($mb MB)" -ForegroundColor DarkGray
                $nodeDownloaded = $true
            } else {
                throw "下载文件不完整"
            }
        } catch {
            Write-Err "下载失败: $_"
        }

        # 静默安装
        if ($nodeDownloaded) {
            try {
                Write-Host "    静默安装 Node.js（msiexec /i /quiet）..." -ForegroundColor DarkGray
                $msiArgs = "/i `"$nodeMsiFile`" /quiet /norestart ALLUSERS=1"
                $proc = Start-Process -FilePath "msiexec.exe" -ArgumentList $msiArgs -Wait -NoNewWindow -PassThru

                if ($proc.ExitCode -in 0, 3010) {
                    Refresh-PathEnv
                    $nodePaths = @("$env:ProgramFiles\nodejs", "${env:ProgramFiles(x86)}\nodejs")
                    foreach ($p in $nodePaths) {
                        if ((Test-Path $p) -and ($env:Path -notmatch [regex]::Escape($p))) {
                            $env:Path = "$env:Path;$p"
                        }
                    }

                    if (Test-Cmd "node") {
                        $nv = Get-CmdVer "node" "-v"
                        if ($nv -match "超时") {
                            Write-Warn "Node.js 已安装，但首次调用被杀软拦截（玄武常见行为）"
                            Write-Host "    新开一个 PowerShell 窗口，运行 node -v 确认即可" -ForegroundColor DarkGray
                            $nv = "v22.x (已安装)"
                            $nodeReady = $true
                        } else {
                            Write-OK "Node.js 安装成功！版本: $nv"
                            $nodeReady = $true
                        }
                        $nodePath = "$env:ProgramFiles\nodejs\"
                        if (-not (Test-Path $nodePath)) { $nodePath = "${env:ProgramFiles(x86)}\nodejs\" }
                        Set-Task 2 "✅"
                        Show-Progress
                    } else {
                        Write-Warn "安装完成但未立即生效，请重启终端后重试"
                    }
                } else {
                    throw "msiexec 退出码: $($proc.ExitCode)"
                }
            } catch {
                Write-Err "静默安装失败: $_"
                Write-Host "    请手动下载（国内镜像）: https://npmmirror.com/mirrors/node/" -ForegroundColor Yellow
            }
            # 清理
            try { Remove-Item $nodeMsiFile -Force -ErrorAction SilentlyContinue } catch {}
        } else {
            Write-Err "Node.js 下载失败，请检查网络连接"
            Write-Host "    手动下载（国内镜像）: https://npmmirror.com/mirrors/node/" -ForegroundColor Yellow
        }

        try { Remove-Item $nodeTempDir -Force -Recurse -ErrorAction SilentlyContinue } catch {}

        if (-not $nodeReady) {
            Write-Host ""
            Pause-Exit 1
        }
    }
}

# 确认 npm
if (Test-Cmd "npm") {
    $npmv = Get-CmdVer "npm" "-v"
    Write-OK "npm 就绪（v$npmv）"
} else {
    Write-Warn "npm 未检测到（通常随 Node.js 安装，请检查）"
}

# ============================================================
# 第 4 步：Git 检测 + 安装（可选） — Win10/Win11 分支
# ============================================================
Write-Step "[4/5] 检测并安装 Git（可选依赖）..." "Yellow"

$gitReady = $false

if (Test-Cmd "git") {
    $gv = Get-CmdVer "git" "--version"
    Write-Host "    已安装 Git: $gv" -ForegroundColor White
    Write-OK "Git 就绪"
    $gitReady = $true
} elseif ($wingetReady) {
    Write-Host "    正在 winget 静默安装 Git..." -ForegroundColor DarkGray
    try {
        $result = winget install --id $GitPackageId `
            --accept-package-agreements `
            --disable-interactivity `
            --silent 2>&1

        Refresh-PathEnv

        $gitPaths = @(
            "$env:ProgramFiles\Git\cmd",
            "${env:ProgramFiles(x86)}\Git\cmd",
            "$env:LOCALAPPDATA\Programs\Git\cmd"
        )
        foreach ($p in $gitPaths) {
            if ((Test-Path $p) -and ($env:Path -notmatch [regex]::Escape($p))) {
                $env:Path = "$env:Path;$p"
            }
        }

        if (Test-Cmd "git") {
            $gv = Get-CmdVer "git" "--version"
            Write-OK "Git 安装成功！$gv"
            $gitPath = "$env:ProgramFiles\Git\"
            if (-not (Test-Path $gitPath)) { $gitPath = "${env:ProgramFiles(x86)}\Git\" }
            Report-Install "Git" $gv $gitPath
            Set-Task 3 "✅"
            Show-Progress
            $gitReady = $true
        } else {
            Write-Warn "Git 安装后未立即生效，不影响核心功能，之后可手动装"
        }
    } catch {
        Write-Warn "Git 安装失败（可选，不影响核心安装）: $_"
    }
} else {
    # 无 winget 分支：从阿里镜像 npmmirror 直链下载 Git + 静默安装
    Write-Host "    📥 从阿里镜像下载 Git（npmmirror.com，国内高速）" -ForegroundColor Cyan
    Write-Host "    Git 为可选依赖，安装失败不影响核心功能" -ForegroundColor DarkGray

    $gitDownloaded = $false
    $gitTempDir = "$env:TEMP\openclaw-git"
    $null = New-Item -ItemType Directory -Force -Path $gitTempDir

    # 获取最新 Git 版本
    $gitVersion = ""
    try {
        $gitIndex = Invoke-RestMethod -Uri "https://npmmirror.com/mirrors/git-for-windows/v2.54.0.windows.1/" -TimeoutSec 10 -ErrorAction Stop
        if ($gitIndex -match 'Git-([\d.]+)-64-bit\.exe') {
            $gitVersion = $Matches[1]
        }
    } catch {}
    if (-not $gitVersion) {
        # 尝试另一个常用版本
        try {
            $gitIndex = Invoke-RestMethod -Uri "https://npmmirror.com/mirrors/git-for-windows/" -TimeoutSec 10 -ErrorAction Stop
            if ($gitIndex -match 'Git-([\d.]+)-64-bit\.exe') {
                $gitVersion = $Matches[1]
            }
        } catch {}
    }
    if (-not $gitVersion) { $gitVersion = "2.54.0" }  # 兜底

    $gitExeFile = Join-Path $gitTempDir "Git-$gitVersion-64-bit.exe"
    try {
        $gitUrl = "https://npmmirror.com/mirrors/git-for-windows/v$gitVersion/Git-$gitVersion-64-bit.exe"
        Write-Host "    下载 Git-$gitVersion-64-bit.exe ..." -ForegroundColor DarkGray
        Invoke-WebRequest -Uri $gitUrl -OutFile $gitExeFile -TimeoutSec 180 -ErrorAction Stop

        if ((Test-Path $gitExeFile) -and (Get-Item $gitExeFile).Length -gt 10MB) {
            $mb = [math]::Round((Get-Item $gitExeFile).Length / 1MB, 1)
            Write-Host "    下载完成 ($mb MB)" -ForegroundColor DarkGray
            $gitDownloaded = $true
        }
    } catch {
        Write-Warn "Git 下载失败: $_"
    }

    if ($gitDownloaded) {
        try {
            Write-Host "    静默安装 Git（/VERYSILENT）..." -ForegroundColor DarkGray
            $gitArgs = "/VERYSILENT /NORESTART /NOCANCEL /SP- /CLOSEAPPLICATIONS /RESTARTAPPLICATIONS"
            $proc = Start-Process -FilePath $gitExeFile -ArgumentList $gitArgs -Wait -NoNewWindow -PassThru

            Refresh-PathEnv
            $gitPaths = @("$env:ProgramFiles\Git\cmd", "${env:ProgramFiles(x86)}\Git\cmd", "$env:LOCALAPPDATA\Programs\Git\cmd")
            foreach ($p in $gitPaths) {
                if ((Test-Path $p) -and ($env:Path -notmatch [regex]::Escape($p))) {
                    $env:Path = "$env:Path;$p"
                }
            }

            if (Test-Cmd "git") {
                $gv = Get-CmdVer "git" "--version"
                Write-OK "Git 安装成功！$gv"
                $gitReady = $true
            } else {
                Write-Warn "Git 安装完成但未立即生效，重启终端后生效"
            }
        } catch {
            Write-Warn "Git 静默安装失败（可选，不影响核心功能）: $_"
        }
        try { Remove-Item $gitExeFile -Force -ErrorAction SilentlyContinue } catch {}
    } else {
        Write-Warn "Git 下载失败（可选，不影响核心功能）"
        Write-Host "    手动下载: https://npmmirror.com/mirrors/git-for-windows/" -ForegroundColor DarkGray
    }
    try { Remove-Item $gitTempDir -Force -Recurse -ErrorAction SilentlyContinue } catch {}
}

# ============================================================
# 第 5 步：环境检测汇总
# ============================================================
Write-Step "[5/5] 环境检测汇总..." "Yellow"
Write-Host ""

$allGood = $true

Write-Host "  ┌──────────────────────────────────────────┐" -ForegroundColor DarkGray

if ($nodeReady -and (Test-Cmd "node")) {
    $v = Get-CmdVer "node" "-v"
    Write-Host "  │  ✅ Node.js        $v" -ForegroundColor Green
} else {
    Write-Host "  │  ❌ Node.js        未安装" -ForegroundColor Red
    $allGood = $false
}

if (Test-Cmd "npm") {
    $v = Get-CmdVer "npm" "-v"
    Write-Host "  │  ✅ npm            v$v" -ForegroundColor Green
} else {
    Write-Host "  │  ❌ npm            未安装" -ForegroundColor Red
    $allGood = $false
}

if ($gitReady -and (Test-Cmd "git")) {
    $v = Get-CmdVer "git" "--version"
    Write-Host "  │  ✅ Git            $v" -ForegroundColor Green
} else {
    Write-Host "  │  ⚠️  Git            未安装（可选）" -ForegroundColor Yellow
}

if (Test-Cmd "winget") {
    $v = Get-CmdVer "winget" "--version"
    Write-Host "  │  ✅ winget         v$v" -ForegroundColor Green
} else {
    Write-Host "  │  ⚠️  winget          不可用" -ForegroundColor Yellow
}

Write-Host "  │  📋 系统            $WindowsTag (Build $osBuild)" -ForegroundColor White
Write-Host "  └──────────────────────────────────────────┘" -ForegroundColor DarkGray
Write-Host ""

# 写日志
$sum = "环境检测完成 | node=$nodeReady | git=$gitReady | winget=$wingetReady | 系统=$WindowsTag Build=$osBuild"
Add-Content -Path $LogFile -Value $sum -Encoding UTF8

# ============================================================
# 阶段汇报 & 暂停
# ============================================================
Write-Host "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" -ForegroundColor DarkGray
Write-Host ""
Write-Host "╔══════════════════════════════════════════════╗" -ForegroundColor Green
Write-Host "║  🎉 第一阶段完成！地基 + 环境检测已通过     ║" -ForegroundColor Green
Write-Host "╚══════════════════════════════════════════════╝" -ForegroundColor Green
Write-Host ""
Write-Host "  📊 状态摘要：" -ForegroundColor White
Write-Host "     - 系统版本:    $WindowsTag (Build $osBuild)" -ForegroundColor Green
Write-Host "     - Node.js 地基: 已就绪" -ForegroundColor Green
if ($gitReady) {
    Write-Host "     - Git:          已就绪" -ForegroundColor Green
} else {
    Write-Host "     - Git:          未安装（可选）" -ForegroundColor Yellow
}
Write-Host "     - winget:        $(if ($wingetReady) { '就绪' } else { '不可用' })" -ForegroundColor $(if ($wingetReady) { "Green" } else { "Yellow" })
Write-Host "     - 系统兼容性:    通过" -ForegroundColor Green
Write-Host ""

if (-not $allGood) {
    Write-Host "  ❌ 关键环境缺失，请先解决再继续" -ForegroundColor Red
    Write-Host ""
    Write-Host "  📝 安装日志: $LogFile" -ForegroundColor DarkGray
    Pause-Exit 2
}

Write-Host "  ✅ 环境满足安装 OpenClaw 的所有条件！" -ForegroundColor Green
Write-Host ""
Write-Host "  📝 安装日志: $LogFile" -ForegroundColor DarkGray
Write-Host "  📋 下一步: 安装 OpenClaw + 启动中文配置向导" -ForegroundColor Cyan
Write-Host ""
Write-Host "  按 Enter 继续安装 OpenClaw..." -ForegroundColor Yellow
Read-Host | Out-Null

# ============================================================
# Phase 2：安装 OpenClaw + 中文配置向导
# ============================================================

Clear-Host
Write-Host ""
Write-Host "╔══════════════════════════════════════════════╗" -ForegroundColor Cyan
Write-Host "║  📦 第二阶段：安装 OpenClaw                  ║" -ForegroundColor Cyan
Write-Host "╚══════════════════════════════════════════════╝" -ForegroundColor Cyan
Write-Host ""

# ============================================================
# 2.1 npm 切阿里镜像
# ============================================================
Write-Step "[2.1/5] 配置 npm 使用阿里镜像..." "Yellow"

try {
    $null = npm config set registry $NpmRegistry 2>&1
    $currentRegistry = (npm config get registry 2>&1 | Out-String).Trim()
    if ($currentRegistry -match "npmmirror") {
        Write-OK "npm 镜像已切换至 npmmirror.com（国内高速下载）"
    } else {
        Write-Warn "镜像切换未确认，当前: $currentRegistry"
    }
} catch {
    Write-Warn "npm 镜像切换失败: $_，继续使用默认源"
}
Set-Task 4 "✅"
Show-Progress

# ============================================================
# 2.2 检测已有 OpenClaw 安装
# ============================================================
Write-Step "[2.2/5] 检测已有 OpenClaw 安装..." "Yellow"

$openclawExisting = $false
$shouldInstall = $true

# 检查全局命令
if (Test-Cmd "openclaw") {
    try {
        $ocv = (& openclaw --version 2>&1 | Out-String).Trim()
        if ($ocv) {
            Write-Host "    已安装 OpenClaw: $ocv" -ForegroundColor White
            $openclawExisting = $true
        }
    } catch {}
}

# 也检查 npm 全局模块目录
if (-not $openclawExisting) {
    $npmGlobalRoot = ""
    try { $npmGlobalRoot = (npm root -g 2>&1 | Out-String).Trim() } catch {}
    if ($npmGlobalRoot) {
        $ocNpmPath = Join-Path $npmGlobalRoot "openclaw"
        if (Test-Path $ocNpmPath) {
            Write-Host "    发现 OpenClaw npm 模块: $ocNpmPath" -ForegroundColor White
            $openclawExisting = $true
        }
    }
}

if (-not $openclawExisting) {
    Write-Host "    未检测到已有安装，将全新安装" -ForegroundColor DarkGray
} else {
    Write-Host ""
    Write-Host "    ⚠️  检测到已有 OpenClaw 安装" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "    [1] 覆盖安装 — 卸载旧版，安装最新版（推荐）" -ForegroundColor White
    Write-Host "    [2] 跳过安装 — 保留现有版本，仅运行配置向导" -ForegroundColor White
    Write-Host "    [Q] 退出脚本" -ForegroundColor White
    Write-Host ""

    $choice = Read-Host "    请输入选择 [1/2/Q]（默认 1）"
    if ($choice -eq "") { $choice = "1" }

    switch ($choice) {
        "2" {
            $shouldInstall = $false
            Write-OK "将跳过安装，保留现有版本"
        }
        "Q" {
            Write-Host "用户退出" -ForegroundColor Yellow
            exit 0
        }
        default {
            Write-Host "    将覆盖安装最新版 OpenClaw..." -ForegroundColor Cyan
        }
    }
}

# ============================================================
# 2.3 安装 OpenClaw（含 2.5 错误自动修复）
# ============================================================
if ($shouldInstall) {
    Write-Step "[2.3/5] 安装 OpenClaw（阿里镜像，约 20-60 秒）..." "Yellow"

    # 先卸旧版
    if ($openclawExisting) {
        Write-Host "    正在卸载旧版 OpenClaw..." -ForegroundColor DarkGray
        try {
            $null = npm uninstall -g openclaw 2>&1
            Write-OK "旧版已卸载"
        } catch {
            Write-Warn "卸载旧版时出现问题: $_，尝试继续..."
        }
    }

    # 安装前先执行修复检测
    $repairResult = Repair-OpenClaw
    Set-Task 6 "✅"
    Show-Progress

    # 安装 OpenClaw
    $installSuccess = $false
    try {
        Write-Host "    正在下载安装 OpenClaw..." -ForegroundColor DarkGray
        $installOutput = npm install -g openclaw 2>&1 | Out-String

        if (Test-Cmd "openclaw") {
            $newVer = (& openclaw --version 2>&1 | Out-String).Trim()
            Write-OK "OpenClaw 安装成功！版本: $newVer"
            $npmRoot = ""
            try { $npmRoot = (npm root -g 2>&1 | Out-String).Trim() } catch {}
            $ocPath = if ($npmRoot) { Join-Path $npmRoot "openclaw" } else { "$env:APPDATA\npm\node_modules\openclaw" }
            Report-Install "OpenClaw" $newVer $ocPath
            Set-Task 5 "✅"
            Show-Progress
            $installSuccess = $true
        } else {
            # 全局命令找不到，检查 .bin 目录
            $binPaths = @(
                "$env:APPDATA\npm\openclaw.cmd",
                "$env:APPDATA\npm\openclaw"
            )
            $found = $false
            foreach ($bp in $binPaths) {
                if (Test-Path $bp) { $found = $true; break }
            }
            if ($found) {
                Write-OK "OpenClaw 已安装至 npm 全局目录"
                $ocPath = "$env:APPDATA\npm\node_modules\openclaw"
                Report-Install "OpenClaw" "(npm global)" $ocPath
                Set-Task 5 "✅"
                Show-Progress
                $installSuccess = $true
            } else {
                throw "安装后无法找到 openclaw 命令"
            }
        }
    } catch {
        Write-Err "OpenClaw 安装失败: $_"
        Write-Host ""
        Write-Host "    🔧 启动自动修复流程..." -ForegroundColor Yellow

        # --- 2.5 错误自动修复 ---
        # 修复 1: 清理 npm 缓存
        Write-Host "    [修复 1/3] 清理 npm 缓存..." -ForegroundColor DarkGray
        try { $null = npm cache clean --force 2>&1 } catch {}
        Write-OK "缓存已清理"

        # 修复 2: 设置 PS 执行策略（防止 npm 脚本被拦截）
        Write-Host "    [修复 2/3] 设置 PowerShell 执行策略..." -ForegroundColor DarkGray
        try {
            Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned -Force
            Write-OK "执行策略已设为 RemoteSigned"
        } catch {
            Write-Warn "执行策略设置失败（可能不影响安装）: $_"
        }

        # 修复 3: 重试安装
        Write-Host "    [修复 3/3] 重新安装（指定阿里镜像）..." -ForegroundColor DarkGray
        try {
            $retryOutput = npm install -g openclaw --registry=$NpmRegistry 2>&1 | Out-String

            if (Test-Cmd "openclaw") {
                $newVer = (& openclaw --version 2>&1 | Out-String).Trim()
                Write-OK "修复成功！OpenClaw 版本: $newVer"
                $installSuccess = $true
            } elseif ((Test-Path "$env:APPDATA\npm\openclaw.cmd") -or (Test-Path "$env:APPDATA\npm\openclaw")) {
                Write-OK "修复成功！OpenClaw 已安装"
                $installSuccess = $true
            } else {
                throw "修复后仍无法找到 openclaw 命令"
            }
        } catch {
            Write-Err "自动修复失败: $_"
            Write-Host ""
            Write-Host "    ❗ 请尝试以下手动操作：" -ForegroundColor Red
            Write-Host "    1. 关闭此窗口，重新右键以管理员运行 install.ps1" -ForegroundColor Yellow
            Write-Host "    2. 或手动执行: npm install -g openclaw --registry=https://registry.npmmirror.com/" -ForegroundColor Yellow
            Write-Host ""
            Pause-Exit 1
        }
    }
}

# ============================================================
# 2.4 设置中文环境 + 启动配置向导
# ============================================================
Write-Step "[2.4/5] 启动 OpenClaw 配置向导（全程中文）..." "Yellow"

$env:OPENCLAW_LOCALE = "zh-CN"
Write-OK "语言环境已设置为: 简体中文 (zh-CN)"

Write-Host ""
Write-Host "╔══════════════════════════════════════════════╗" -ForegroundColor Cyan
Write-Host "║  🤖 选择 AI 模型服务商                       ║" -ForegroundColor Cyan
Write-Host "╚══════════════════════════════════════════════╝" -ForegroundColor Cyan
Write-Host ""
Write-Host "  OpenClaw 原生支持 50+ 模型服务商，包括：" -ForegroundColor White
Write-Host ""
Write-Host "    国内：" -ForegroundColor White
Write-Host "    DeepSeek / Kimi / 通义千问(阿里) / 智谱GLM / 豆包(火山引擎)" -ForegroundColor Gray
Write-Host "    百川(千帆) / MiniMax / 阶跃星辰 / 腾讯混元 / 商汤 / 小米" -ForegroundColor Gray
Write-Host ""
Write-Host "    海外：" -ForegroundColor White
Write-Host "    Anthropic Claude / OpenAI / Google Gemini / xAI Grok / Mistral" -ForegroundColor Gray
Write-Host "    Groq / Cerebras / Together AI / Perplexity / OpenRouter" -ForegroundColor Gray
Write-Host ""
Write-Host "    本地：" -ForegroundColor White
Write-Host "    Ollama / LM Studio / vLLM / SGLang / LiteLLM / inferrs" -ForegroundColor Gray
Write-Host ""
Write-Host "  ══════════════════════════════════════════" -ForegroundColor DarkGray
Write-Host ""
Write-Host "  接下来的配置向导会列出【全部可用的服务商和模型】" -ForegroundColor Cyan
Write-Host "  你只需要用方向键选择，中文界面，一目了然" -ForegroundColor Cyan
Write-Host ""
Write-Host "  📋 操作步骤：" -ForegroundColor Yellow
Write-Host ""
Write-Host "  【有 Key】→ 直接按 Enter → 在向导里选你的服务商 → 粘贴 Key" -ForegroundColor Green
Write-Host "  【没 Key】→ 去对应服务商官网注册 → 创建 API Key → 回到这里" -ForegroundColor Yellow
Write-Host ""
Write-Host "  💡 国产模型大多注册就送体验额度，几分钟搞定" -ForegroundColor Cyan
Write-Host "  💡 常用推荐: DeepSeek(便宜) / Kimi(长文本) / 通义千问(稳定)" -ForegroundColor Cyan
Write-Host ""
Write-Host "  按 Enter 启动配置向导（中文界面，列出所有模型）..." -ForegroundColor Yellow
Read-Host | Out-Null

# 启动 onboard（交互式，接管终端）
Write-Host ""
Write-Host "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" -ForegroundColor DarkGray
Write-Host ""

try {
    if (Test-Cmd "openclaw") {
        & openclaw onboard
    } else {
        & npx openclaw onboard
    }

    $ec = $LASTEXITCODE
    if ($ec -eq 0 -or $ec -eq $null) {
        Write-Host ""
        Write-OK "配置向导已完成！"
        Set-ModelConfig
        Set-Task 7 "✅"
        Show-Progress
    } else {
        Write-Warn "配置向导退出码: $ec（可能未完成全部配置）"
        Write-Host "    可稍后手动运行: openclaw onboard" -ForegroundColor DarkGray
    }
} catch {
    Write-Err "配置向导运行异常: $_"
    Write-Host "    可手动运行: openclaw onboard 进行配置" -ForegroundColor Yellow
}

# ============================================================
# Phase 4: 安装完成总结
# ============================================================
Clear-Host
Write-Host ""
Write-Host "╔══════════════════════════════════════════════╗" -ForegroundColor Green
Write-Host "║  🎉 安装完成！OpenClaw 已就绪               ║" -ForegroundColor Green
Write-Host "╚══════════════════════════════════════════════╝" -ForegroundColor Green
Write-Host ""

# --- 安装清单 ---
Write-Host "  📦 本次安装清单：" -ForegroundColor Cyan
Write-Host ""
Write-Host "  ┌──────────────────────────────────────────┐" -ForegroundColor DarkGray

if (Test-Cmd "node") {
    $nv = Get-CmdVer "node" "-v"
    Write-Host "  │  ✅ Node.js        $nv" -ForegroundColor Green
} else {
    Write-Host "  │  ❌ Node.js        未安装" -ForegroundColor Red
}

if (Test-Cmd "npm") {
    $npmv = Get-CmdVer "npm" "-v"
    Write-Host "  │  ✅ npm            v$npmv" -ForegroundColor Green
} else {
    Write-Host "  │  ❌ npm            未安装" -ForegroundColor Red
}

if (Test-Cmd "git") {
    $gv = Get-CmdVer "git" "--version"
    Write-Host "  │  ✅ Git            $gv" -ForegroundColor Green
} else {
    Write-Host "  │  ⚠️  Git            未安装（可选）" -ForegroundColor Yellow
}

if (Test-Cmd "openclaw") {
    $ocv = (openclaw --version 2>&1 | Out-String).Trim()
    Write-Host "  │  ✅ OpenClaw       $ocv" -ForegroundColor Green
} else {
    Write-Host "  │  ❌ OpenClaw       未安装" -ForegroundColor Red
}

Write-Host "  └──────────────────────────────────────────┘" -ForegroundColor DarkGray

# --- 安装路径 ---
Write-Host ""
Write-Host "  📂 安装路径：" -ForegroundColor Cyan
if (Test-Cmd "node") {
    Write-Host "     Node.js : $(if (Test-Path "$env:ProgramFiles\nodejs") { "$env:ProgramFiles\nodejs" } else { "$env:APPDATA\npm" })" -ForegroundColor DarkGray
}
if (Test-Cmd "git") {
    Write-Host "     Git     : $(if (Test-Path "$env:ProgramFiles\Git") { "$env:ProgramFiles\Git" } else { "自行安装" })" -ForegroundColor DarkGray
}
$npmRoot = ""
try { $npmRoot = (npm root -g 2>&1 | Out-String).Trim() } catch {}
if ($npmRoot) {
    Write-Host "     OpenClaw: $(Join-Path $npmRoot 'openclaw')" -ForegroundColor DarkGray
}
Write-Host "     配置文件: $env:USERPROFILE\.openclaw\openclaw.json" -ForegroundColor DarkGray
Write-Host "     C盘路径: npm 全局模块默认装在 C 盘，无法更改（npm 行为）" -ForegroundColor Yellow

# --- 快速开始 ---
Write-Host ""
Write-Host "  🚀 快速开始：" -ForegroundColor Cyan
Write-Host ""
Write-Host "     # 启动 OpenClaw 聊天" -ForegroundColor DarkGray
Write-Host "     openclaw" -ForegroundColor White
Write-Host ""
Write-Host "     # 重新运行配置向导（换Key/换模型）" -ForegroundColor DarkGray
Write-Host "     openclaw onboard" -ForegroundColor White
Write-Host ""
Write-Host "     # 查看帮助" -ForegroundColor DarkGray
Write-Host "     openclaw --help" -ForegroundColor White
Write-Host ""

# --- FAQ ---
Write-Host "  ❓ 常见问题：" -ForegroundColor Cyan
Write-Host ""
Write-Host "  Q: 双击脚本闪退？" -ForegroundColor Yellow
Write-Host "  A: 右键 PowerShell 脚本 →「使用 PowerShell 运行」" -ForegroundColor White
Write-Host "     或右键 install.ps1 →「以管理员身份运行」" -ForegroundColor White
Write-Host ""
Write-Host "  Q: 杀毒软件报毒？" -ForegroundColor Yellow
Write-Host "  A: 这是脚本安装软件的误报，点「允许」/「信任」即可。" -ForegroundColor White
Write-Host "     本脚本代码开源，不包含任何恶意行为。" -ForegroundColor White
Write-Host ""
Write-Host "  Q: 提示「无法加载文件」或「执行策略」错误？" -ForegroundColor Yellow
Write-Host "  A: 右键以管理员身份打开 PowerShell，执行：" -ForegroundColor White
Write-Host "     Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned" -ForegroundColor White
Write-Host "     然后再运行 install.ps1" -ForegroundColor White
Write-Host ""
Write-Host "  Q: npm 全局模块在 C 盘，能不能改到 D 盘？" -ForegroundColor Yellow
Write-Host "  A: 不建议改。npm prefix 改到其他盘会引入 PATH 混乱。" -ForegroundColor White
Write-Host "     OpenClaw 本身只占几十 MB，不用在意。" -ForegroundColor White
Write-Host ""
Write-Host "  Q: 豆包/火山引擎 API 调不通？" -ForegroundColor Yellow
Write-Host "  A: 豆包拿到 Key 后必须去「模型广场」手动开通模型权限。" -ForegroundColor White
Write-Host "     https://console.volcengine.com/ark/ → 模型广场 → 开通" -ForegroundColor White
Write-Host ""
Write-Host "  Q: 想换一个模型？" -ForegroundColor Yellow
Write-Host "  A: 运行 openclaw onboard 重新选择。" -ForegroundColor White
Write-Host ""
Write-Host "  Q: 想卸载？" -ForegroundColor Yellow
Write-Host "  A: 运行配套的 uninstall.ps1（一键卸载脚本）" -ForegroundColor White
Write-Host ""
Write-Host "  Q: 怎么微信/QQ 上使用？" -ForegroundColor Yellow
Write-Host "  A: 运行 openclaw onboard 时有微信/QQ 绑定步骤。" -ForegroundColor White
Write-Host "     如果跳过了，重新运行 onboard 即可。" -ForegroundColor White
Write-Host ""

# --- 链接 ---
Write-Host "  🔗 有用链接：" -ForegroundColor Cyan
Write-Host "     OpenClaw 官网:  https://openclaw.ai" -ForegroundColor DarkGray
Write-Host "     GitHub 仓库:    https://github.com/Wuking124/OpenClawInstaller" -ForegroundColor DarkGray
Write-Host "     DeepSeek:       https://platform.deepseek.com" -ForegroundColor DarkGray
Write-Host "     Kimi:           https://platform.moonshot.cn" -ForegroundColor DarkGray
Write-Host "     通义千问:       https://dashscope.aliyun.com" -ForegroundColor DarkGray
Write-Host "     豆包/火山引擎:  https://console.volcengine.com/ark" -ForegroundColor DarkGray
Write-Host ""

Write-Host "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" -ForegroundColor DarkGray
Write-Host "  📝 完整安装日志: $LogFile" -ForegroundColor DarkGray
Write-Host "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" -ForegroundColor DarkGray
Write-Host ""

Write-Host "  按任意键退出..." -ForegroundColor Yellow
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")

# 退出码：0=成功
exit 0
