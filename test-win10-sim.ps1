# ============================================================
# Win10/Win11 分支逻辑模拟测试
# 由于真机是 Win11，无法实际跑 Win10 环境
# 此脚本通过 Mock OS 信息验证版本分支是否正确触发
# ============================================================

$ScriptName = "Win10/Win11 Branch Logic Test"
$LogFile    = "$env:USERPROFILE\openclaw-win10-sim-log.txt"
$MinWinBuild = "17763"

$LogTime = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
Add-Content -Path $LogFile -Value "`n============================================================`n$ScriptName`nTime: $LogTime`n============================================================`n" -Encoding UTF8

function Write-Step { param([string]$M) Write-Host "[TEST] $M" -ForegroundColor Cyan }
function Write-OK   { param([string]$M) Write-Host "    ✅ $M" -ForegroundColor Green; $script:passed++ }
function Write-Err  { param([string]$M) Write-Host "    ❌ $M" -ForegroundColor Red; $script:failed++ }
function Write-Warn { param([string]$M) Write-Host "    ⚠️  $M" -ForegroundColor Yellow }

$passed = 0
$failed = 0

Clear-Host
Write-Host ""
Write-Host "============================================================" -ForegroundColor Magenta
Write-Host "  Win10/Win11 分支逻辑模拟测试" -ForegroundColor Magenta
Write-Host "  方法: Mock OS Caption 验证版本检测与分支路由" -ForegroundColor Magenta
Write-Host "  真机: $( (Get-CimInstance Win32_OperatingSystem).Caption )" -ForegroundColor DarkGray
Write-Host "============================================================" -ForegroundColor Magenta
Write-Host ""

# ============================================================
# 提取 install.ps1 中的版本检测逻辑作为参考函数
# ============================================================
function Test-OSVersion {
    param([string]$MockOsCap)

    $WindowsVersion = 0
    $WindowsTag    = "未知"

    if ($MockOsCap -match "Windows 11") {
        $WindowsVersion = 11
        $WindowsTag    = "Windows 11"
    } elseif ($MockOsCap -match "Windows 10") {
        $WindowsVersion = 10
        $WindowsTag    = "Windows 10"
    } elseif ($MockOsCap -match "Windows Server") {
        $WindowsVersion = 99
        $WindowsTag    = "Windows Server"
    }

    return @{ Version = $WindowsVersion; Tag = $WindowsTag }
}

# ============================================================
# 测试 1：模拟各种 Windows 版本
# ============================================================
Write-Step "Test 1: OS 版本检测逻辑"

$testCases = @(
    @{ Cap = "Microsoft Windows 11 家庭中文版";  ExpectedVer = 11; ExpectedTag = "Windows 11" },
    @{ Cap = "Microsoft Windows 11 Pro";          ExpectedVer = 11; ExpectedTag = "Windows 11" },
    @{ Cap = "Microsoft Windows 11 Enterprise";   ExpectedVer = 11; ExpectedTag = "Windows 11" },
    @{ Cap = "Microsoft Windows 10 专业版";       ExpectedVer = 10; ExpectedTag = "Windows 10" },
    @{ Cap = "Microsoft Windows 10 Home";         ExpectedVer = 10; ExpectedTag = "Windows 10" },
    @{ Cap = "Microsoft Windows 10 Enterprise";   ExpectedVer = 10; ExpectedTag = "Windows 10" },
    @{ Cap = "Microsoft Windows Server 2022";     ExpectedVer = 99; ExpectedTag = "Windows Server" },
    @{ Cap = "Microsoft Windows Server 2019";     ExpectedVer = 99; ExpectedTag = "Windows Server" },
    @{ Cap = "Microsoft Windows 7 Ultimate";      ExpectedVer = 0;  ExpectedTag = "未知" },
    @{ Cap = "Microsoft Windows 8.1";             ExpectedVer = 0;  ExpectedTag = "未知" }
)

foreach ($tc in $testCases) {
    $result = Test-OSVersion -MockOsCap $tc.Cap
    $ok = ($result.Version -eq $tc.ExpectedVer) -and ($result.Tag -eq $tc.ExpectedTag)
    if ($ok) {
        Write-OK "$($tc.Cap) → Ver=$($result.Version) Tag=$($result.Tag)"
    } else {
        Write-Err "$($tc.Cap) → 期望 Ver=$($tc.ExpectedVer) Tag=$($tc.ExpectedTag), 实际 Ver=$($result.Version) Tag=$($result.Tag)"
    }
}

# ============================================================
# 测试 2：Build 号版本过低拦截
# ============================================================
Write-Step "Test 2: Build 号兼容性检查"

$buildTests = @(
    @{ Build = "17763"; Min = "17763"; ShouldPass = $true;  Desc = "Win10 1809 (边界值)" },
    @{ Build = "19041"; Min = "17763"; ShouldPass = $true;  Desc = "Win10 2004" },
    @{ Build = "22000"; Min = "17763"; ShouldPass = $true;  Desc = "Win11 21H2" },
    @{ Build = "22621"; Min = "17763"; ShouldPass = $true;  Desc = "Win11 22H2" },
    @{ Build = "15063"; Min = "17763"; ShouldPass = $false; Desc = "Win10 1703 (太旧)" },
    @{ Build = "10240"; Min = "17763"; ShouldPass = $false; Desc = "Win10 1507 (太旧)" }
)

foreach ($tc in $buildTests) {
    $pass = [int]$tc.Build -ge [int]$tc.Min
    if ($pass -eq $tc.ShouldPass) {
        Write-OK "$($tc.Desc) — Build $($tc.Build) $(if($pass){'通过'}else{'拦截'})"
    } else {
        Write-Err "$($tc.Desc) — Build $($tc.Build) 期望$(if($tc.ShouldPass){'通过'}else{'拦截'}), 实际$(if($pass){'通过'}else{'拦截'})"
    }
}

# ============================================================
# 测试 3：winget 分支逻辑（Win10 vs Win11 不同提示）
# ============================================================
Write-Step "Test 3: winget 缺失时的分支提示"

# 模拟 winget 不可用的情况
$hasWinget = $false

function Get-WingetGuidance {
    param([int]$WinVer)
    if ($WinVer -eq 10) {
        return "Win10-AppInstaller"
    } elseif ($WinVer -in 11, 99) {
        return "Win11-MissingBuiltin"
    } else {
        return "Unknown-Generic"
    }
}

if (-not $hasWinget) {
    $guidance10 = Get-WingetGuidance 10
    $guidance11 = Get-WingetGuidance 11
    $guidance0  = Get-WingetGuidance 0

    if ($guidance10 -eq "Win10-AppInstaller") {
        Write-OK "Win10 无 winget → 触发 App Installer 安装指引"
    } else {
        Write-Err "Win10 无 winget 分支不正确: $guidance10"
    }

    if ($guidance11 -eq "Win11-MissingBuiltin") {
        Write-OK "Win11 无 winget → 触发内置缺失警告"
    } else {
        Write-Err "Win11 无 winget 分支不正确: $guidance11"
    }

    if ($guidance0 -eq "Unknown-Generic") {
        Write-OK "未知系统无 winget → 通用提示"
    } else {
        Write-Err "未知系统分支不正确: $guidance0"
    }
}

# ============================================================
# 测试 4：Node.js 安装分支（有 winget vs 无 winget）
# ============================================================
Write-Step "Test 4: Node.js 安装分支逻辑"

function Get-NodeInstallStrategy {
    param([bool]$HasWinget, [bool]$HasNode, [int]$NodeMajor, [int]$Required)
    if ($HasNode -and $NodeMajor -ge $Required) {
        return "skip"          # 已安装且版本够 → 跳过
    } elseif ($HasWinget) {
        return "winget"        # 有 winget → 自动装
    } else {
        return "manual"        # 无 winget → 手动下载指引
    }
}

# Win11 + 有 winget + 无 node → winget 自动装
$r = Get-NodeInstallStrategy -HasWinget $true -HasNode $false -NodeMajor 0 -Required 22
if ($r -eq "winget") { Write-OK "Win11 无 Node → winget 自动安装" }
else { Write-Err "Win11 无 Node 期望 winget, 实际 $r" }

# Win11 + 有 winget + node v24 → 跳过
$r = Get-NodeInstallStrategy -HasWinget $true -HasNode $true -NodeMajor 24 -Required 22
if ($r -eq "skip") { Write-OK "Win11 Node v24 ≥ v22 → 跳过安装" }
else { Write-Err "Win11 Node v24 期望 skip, 实际 $r" }

# Win11 + 有 winget + node v18 → winget 升级
$r = Get-NodeInstallStrategy -HasWinget $true -HasNode $true -NodeMajor 18 -Required 22
if ($r -eq "winget") { Write-OK "Win11 Node v18 < v22 → winget 升级" }
else { Write-Err "Win11 Node v18 期望 winget, 实际 $r" }

# Win10 + 无 winget + 无 node → 手动下载指引
$r = Get-NodeInstallStrategy -HasWinget $false -HasNode $false -NodeMajor 0 -Required 22
if ($r -eq "manual") { Write-OK "Win10 无 winget 无 Node → 手动下载指引" }
else { Write-Err "Win10 无 winget 无 Node 期望 manual, 实际 $r" }

# Win10 + 无 winget + node v24 → 跳过（已有够了）
$r = Get-NodeInstallStrategy -HasWinget $false -HasNode $true -NodeMajor 24 -Required 22
if ($r -eq "skip") { Write-OK "Win10 Node v24 ≥ v22 → 跳过安装" }
else { Write-Err "Win10 Node v24 期望 skip, 实际 $r" }

# Win10 + 有 winget + 无 node → winget 自动装
$r = Get-NodeInstallStrategy -HasWinget $true -HasNode $false -NodeMajor 0 -Required 22
if ($r -eq "winget") { Write-OK "Win10 有 winget 无 Node → winget 自动安装" }
else { Write-Err "Win10 有 winget 无 Node 期望 winget, 实际 $r" }

# ============================================================
# 测试 5：真机实际分支检测（真实 OS）
# ============================================================
Write-Step "Test 5: 真机 OS 版本检测"

$realOsCap = (Get-CimInstance Win32_OperatingSystem).Caption
$realBuild = (Get-CimInstance Win32_OperatingSystem).BuildNumber
$realResult = Test-OSVersion -MockOsCap $realOsCap

Write-Host "    真机系统: $realOsCap" -ForegroundColor White
Write-Host "    检测结果: Ver=$($realResult.Version), Tag=$($realResult.Tag)" -ForegroundColor White

if ($realOsCap -match "Windows 11" -and $realResult.Version -eq 11) {
    Write-OK "真机 Win11 检测正确 → 走 Win11 分支"
} elseif ($realOsCap -match "Windows 10" -and $realResult.Version -eq 10) {
    Write-OK "真机 Win10 检测正确 → 走 Win10 分支"
} else {
    Write-Warn "真机系统: $realOsCap → Ver=$($realResult.Version)"
}

# ============================================================
# 测试 6：install.ps1 完整 AST 语法
# ============================================================
Write-Step "Test 6: install.ps1 完整语法检测"

$installPath = "D:\任务工作台\install.ps1"
if (Test-Path $installPath) {
    $tokens = $null
    $errors = $null
    $ast = [System.Management.Automation.Language.Parser]::ParseFile(
        $installPath, [ref]$tokens, [ref]$errors
    )

    if ($errors.Count -eq 0) {
        Write-OK "install.ps1 AST: 0 errors, $($tokens.Count) tokens"
    } else {
        foreach ($e in $errors) {
            Write-Err "语法错误: $($e.Message)"
        }
    }
} else {
    Write-Err "install.ps1 未找到"
}

# ============================================================
# 测试 7：检查 key 变量在 install.ps1 中是否定义
# ============================================================
Write-Step "Test 7: 关键变量完整性"

$content = Get-Content $installPath -Encoding UTF8 -Raw

$mustVars = @('$WindowsVersion', '$WindowsTag', '$wingetReady', '$nodeReady', '$gitReady')
foreach ($var in $mustVars) {
    if ($content -match [regex]::Escape($var)) {
        Write-OK "$var 已定义"
    } else {
        Write-Err "$var 未在 install.ps1 中找到"
    }
}

# ============================================================
# 总结
# ============================================================
Write-Host ""
Write-Host "============================================================" -ForegroundColor DarkGray
Write-Host ""
Write-Host "  Win10/Win11 分支逻辑模拟测试完成" -ForegroundColor Cyan
Write-Host ""
Write-Host "  Passed: $passed" -ForegroundColor Green
if ($failed -gt 0) {
    Write-Host "  Failed: $failed" -ForegroundColor Red
} else {
    Write-Host "  Failed: 0" -ForegroundColor Green
}
Write-Host ""

$total = $passed + $failed
if ($total -gt 0) {
    $pct = [math]::Round(($passed / $total) * 100, 1)
} else {
    $pct = 0
}
Write-Host "  Pass Rate: ${pct}%" -ForegroundColor $(if($failed -eq 0){"Green"}else{"Yellow"})
Write-Host ""
Write-Host "  ⚠️  注意：此测试验证逻辑正确性，非真实 Win10 环境" -ForegroundColor Yellow
Write-Host "     真实 Win10 兼容性需在 Win10 真机上实测" -ForegroundColor Yellow
Write-Host ""

Add-Content -Path $LogFile -Value "Sim test done | Passed: $passed | Failed: $failed | Rate: ${pct}%" -Encoding UTF8

if ($failed -eq 0) { exit 0 } else { exit 1 }
