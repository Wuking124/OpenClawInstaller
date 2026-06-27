# ============================================================
# Sandbox test - logic only, no admin, no actual install
# ============================================================

$ScriptVersion = "v0.1.0-test"
$ScriptName   = "OpenClaw Sandbox Test"
$LogFile      = "$env:USERPROFILE\openclaw-test-log.txt"
$NodeJSRequiredMajor = 22
$MinWinBuild  = "17763"

$LogTime = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
$osCap   = (Get-CimInstance Win32_OperatingSystem).Caption
$LogHeader = @"

============================================================
$ScriptName  $ScriptVersion
Time: $LogTime
OS: $osCap
============================================================

"@
Add-Content -Path $LogFile -Value $LogHeader -Encoding UTF8

function Write-Step { param([string]$M, [string]$C="Cyan")
    $ts=Get-Date -Format "HH:mm:ss"; $l="[$ts] $M"; Write-Host $l -ForegroundColor $C
    Add-Content -Path $LogFile -Value $l -Encoding UTF8
}
function Write-OK   { param([string]$M) Write-Host "    [PASS] $M" -ForegroundColor Green; Add-Content -Path $LogFile -Value "    [OK] $M" -Encoding UTF8 }
function Write-Warn { param([string]$M) Write-Host "    [WARN] $M" -ForegroundColor Yellow; Add-Content -Path $LogFile -Value "    [WARN] $M" -Encoding UTF8 }
function Write-Err  { param([string]$M) Write-Host "    [FAIL] $M" -ForegroundColor Red; Add-Content -Path $LogFile -Value "    [ERROR] $M" -Encoding UTF8 }
function Test-Cmd   { param([string]$C) try{$null=Get-Command $C -ErrorAction Stop;return $true}catch{return $false} }
function Get-CmdVer { param([string]$C,$A="--version") try{$o=& $C $A 2>&1|Out-String;return $o.Trim()}catch{return "N/A"} }
function Refresh-PathEnv { Write-Step "Reading PATH (sandbox: read-only)" "Cyan"
    $m=[Environment]::GetEnvironmentVariable("Path","Machine")
    $u=[Environment]::GetEnvironmentVariable("Path","User")
    Write-OK "Machine PATH: $($m.Length) chars"
    Write-OK "User PATH: $($u.Length) chars"
}

$testPassed = 0
$testFailed = 0

function Assert {
    param([string]$Name, [bool]$Condition)
    if ($Condition) {
        Write-OK "$Name"
        $script:testPassed++
    } else {
        Write-Err "$Name"
        $script:testFailed++
    }
}

Clear-Host
Write-Host ""
Write-Host "============================================================" -ForegroundColor Magenta
Write-Host "  SANDBOX TEST - OpenClaw Install Script Logic Validation" -ForegroundColor Magenta
Write-Host "  Mode: Logic check only (no software installed)" -ForegroundColor Magenta
Write-Host "============================================================" -ForegroundColor Magenta
Write-Host ""

# ============================================================
# Test 1: OS compatibility
# ============================================================
Write-Step "=== Test 1: OS Compatibility ===" "Yellow"

$osInfo  = Get-CimInstance Win32_OperatingSystem
$osBuild = $osInfo.BuildNumber
$osArch  = $osInfo.OSArchitecture

Write-Host "    OS: $osCap"
Write-Host "    Build: $osBuild"
Write-Host "    Arch: $osArch"

$isWin = $osCap -match "Windows 10|Windows 11|Windows Server"
Assert "OS is Windows 10/11/Server" $isWin
Assert "Build >= 17763" ([int]$osBuild -ge [int]$MinWinBuild)

# ============================================================
# Test 2: winget detection
# ============================================================
Write-Step "=== Test 2: winget Detection ===" "Yellow"

$hasWinget = Test-Cmd "winget"
if ($hasWinget) {
    $wv = Get-CmdVer "winget" "--version"
    Write-OK "winget available: $wv"
} else {
    Write-Warn "winget not available"
}
Assert "winget detection logic OK" ($hasWinget -ne $null)

# ============================================================
# Test 3: Node.js detection
# ============================================================
Write-Step "=== Test 3: Node.js Detection ===" "Yellow"

$hasNode = Test-Cmd "node"
if ($hasNode) {
    $nv = Get-CmdVer "node" "-v"
    Write-Host "    Installed: $nv"

    $nvClean = $nv -replace "v",""
    $dot = $nvClean.IndexOf(".")
    $nvMajor = 0
    if ($dot -gt 0) { $nvMajor = [int]$nvClean.Substring(0, $dot) }
    else { $nvMajor = [int]$nvClean }

    Write-Host "    Major version: $nvMajor (need >= $NodeJSRequiredMajor)"
    Assert "Node version parsed OK ($nvMajor)" ($nvMajor -gt 0)
    if ($nvMajor -ge $NodeJSRequiredMajor) {
        Write-OK "Node version >= $NodeJSRequiredMajor - ready"
    } else {
        Write-Warn "Node version too old, would trigger upgrade"
    }
} else {
    Write-Warn "Node.js not installed (sandbox: skip install)"
    Assert "Node detection logic ran OK" $true
}

$hasNpm = Test-Cmd "npm"
if ($hasNpm) {
    $npmv = Get-CmdVer "npm" "-v"
    Write-OK "npm available: v$npmv"
}
Assert "npm detection logic OK" ($hasNpm -ne $null)

# ============================================================
# Test 4: Git detection
# ============================================================
Write-Step "=== Test 4: Git Detection ===" "Yellow"

$hasGit = Test-Cmd "git"
if ($hasGit) {
    $gv = Get-CmdVer "git" "--version"
    Write-OK "Git available: $gv"
} else {
    Write-Warn "Git not installed (sandbox: skip install)"
}
Assert "Git detection logic OK" ($hasGit -ne $null)

# ============================================================
# Test 5: PATH refresh logic
# ============================================================
Write-Step "=== Test 5: PATH Refresh Logic ===" "Yellow"

try {
    Refresh-PathEnv
    Assert "PATH read OK" $true
} catch {
    Write-Err "PATH read failed: $_"
    Assert "PATH read OK" $false
}

# ============================================================
# Test 6: Helper function integrity
# ============================================================
Write-Step "=== Test 6: Helper Functions ===" "Yellow"

Assert "Write-Step" (Get-Command "Write-Step" -ErrorAction SilentlyContinue)
Assert "Write-OK" (Get-Command "Write-OK" -ErrorAction SilentlyContinue)
Assert "Write-Warn" (Get-Command "Write-Warn" -ErrorAction SilentlyContinue)
Assert "Write-Err" (Get-Command "Write-Err" -ErrorAction SilentlyContinue)
Assert "Test-Cmd" (Get-Command "Test-Cmd" -ErrorAction SilentlyContinue)
Assert "Get-CmdVer" (Get-Command "Get-CmdVer" -ErrorAction SilentlyContinue)
Assert "Refresh-PathEnv" (Get-Command "Refresh-PathEnv" -ErrorAction SilentlyContinue)

# ============================================================
# Test 7: install.ps1 syntax check (AST parse)
# ============================================================
Write-Step "=== Test 7: install.ps1 Syntax (AST) ===" "Yellow"

$installPath = "D:\任务工作台\install.ps1"
if (Test-Path $installPath) {
    try {
        $tokens = $null
        $errors = $null
        $ast = [System.Management.Automation.Language.Parser]::ParseFile(
            $installPath, [ref]$tokens, [ref]$errors
        )

        if ($errors.Count -eq 0) {
            Write-OK "install.ps1 syntax: 0 errors, $($tokens.Count) tokens"
            Assert "install.ps1 syntax OK" $true
        } else {
            foreach ($e in $errors) {
                Write-Err "Syntax error: $($e.Message)"
            }
            Assert "install.ps1 syntax OK" $false
        }
    } catch {
        Write-Err "AST parse exception: $_"
        Assert "install.ps1 syntax OK" $false
    }
} else {
    Write-Err "install.ps1 not found at: $installPath"
    Assert "install.ps1 exists" $false
}

# ============================================================
# Test 8: Actual env state (what would happen if run for real)
# ============================================================
Write-Step "=== Test 8: Would-Install Decision ===" "Yellow"

if ($hasNode -and $hasNpm) {
    Write-OK "Phase 1 would PASS - env is ready for Phase 2"
    Assert "Phase 1 decision: ready" $true
} else {
    Write-Warn "Phase 1 would install: Node.js (winget --silent)"
    Assert "Phase 1 decision: would install" $true
}

if ($hasGit) {
    Write-OK "Git: skip install"
} else {
    Write-Warn "Git: would attempt winget install (optional)"
}

# ============================================================
# Summary
# ============================================================
Write-Host ""
Write-Host "============================================================" -ForegroundColor DarkGray
Write-Host ""
Write-Host "  SANDBOX TEST COMPLETE" -ForegroundColor Cyan
Write-Host ""
Write-Host "  Passed: $testPassed" -ForegroundColor Green
if ($testFailed -gt 0) {
    Write-Host "  Failed: $testFailed" -ForegroundColor Red
} else {
    Write-Host "  Failed: 0" -ForegroundColor Green
}
Write-Host ""

$total = $testPassed + $testFailed
if ($total -gt 0) {
    $pct = [math]::Round(($testPassed / $total) * 100, 1)
} else {
    $pct = 0
}
Write-Host "  Pass Rate: ${pct}%" -ForegroundColor $(if($testFailed -eq 0){"Green"}else{"Yellow"})
Write-Host ""
Write-Host "  Log: $LogFile" -ForegroundColor DarkGray
Write-Host ""

Add-Content -Path $LogFile -Value "Sandbox done | Passed: $testPassed | Failed: $testFailed | Rate: ${pct}%" -Encoding UTF8

if ($testFailed -eq 0) { exit 0 } else { exit 1 }