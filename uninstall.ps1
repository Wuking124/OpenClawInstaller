#Requires -RunAsAdministrator

# ============================================================
# 🦞 OpenClaw 一键卸载脚本
# 版本: v1.0.0
# 作者: 大帅
# 许可证: MIT
# 说明: 干净移除 OpenClaw 及相关配置
# ============================================================

$ScriptVersion = "v1.0.0"
$Host.UI.RawUI.WindowTitle = "OpenClaw 卸载"

Write-Host ""
Write-Host "╔══════════════════════════════════════════════╗" -ForegroundColor Cyan
Write-Host "║  🦞 OpenClaw 一键卸载  $ScriptVersion          ║" -ForegroundColor Cyan
Write-Host "╚══════════════════════════════════════════════╝" -ForegroundColor Cyan
Write-Host ""
Write-Host "  本脚本将移除以下内容：" -ForegroundColor White
Write-Host "  1. OpenClaw npm 全局模块" -ForegroundColor Gray
Write-Host "  2. OpenClaw 命令行入口" -ForegroundColor Gray
Write-Host "  3. ~/.openclaw 配置文件（可选）" -ForegroundColor Gray
Write-Host "  4. npm 全局 bin 目录中的残留" -ForegroundColor Gray
Write-Host ""
Write-Host "  ⚠️  不会卸载 Node.js / Git / npm（它们是独立软件）" -ForegroundColor Yellow
Write-Host ""

$keepConfig = $false
Write-Host "  是否保留配置文件（API Key / 聊天记录等）？" -ForegroundColor White
Write-Host "  [1] 完全卸载 — 删除所有内容" -ForegroundColor White
Write-Host "  [2] 保留配置 — 删除程序，保留 ~/.openclaw 文件夹（推荐）" -ForegroundColor White
Write-Host ""
$choice = Read-Host "  请输入选择 [1/2]（默认 2）"
if ($choice -eq "") { $choice = "2" }
if ($choice -eq "2") { $keepConfig = $true }

Write-Host ""
Write-Host "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" -ForegroundColor DarkGray
Write-Host ""

# 1. 卸载 npm 全局模块
Write-Host "[1/4] 卸载 OpenClaw npm 模块..." -ForegroundColor Yellow
try {
    npm uninstall -g openclaw 2>&1 | Out-Null
    Write-Host "    ✅ npm 全局模块已卸载" -ForegroundColor Green
} catch {
    Write-Host "    ⚠️  npm 卸载失败: $_" -ForegroundColor Yellow
}

# 2. 清理残留文件
Write-Host "[2/4] 清理残留文件..." -ForegroundColor Yellow
$cleanPaths = @(
    "$env:APPDATA\npm\node_modules\openclaw",
    "$env:LOCALAPPDATA\npm-cache\_npx",
    "$env:APPDATA\npm\openclaw",
    "$env:APPDATA\npm\openclaw.cmd",
    "$env:APPDATA\npm\openclaw.ps1"
)
foreach ($cp in $cleanPaths) {
    try {
        if (Test-Path $cp) {
            Remove-Item -Recurse -Force $cp -ErrorAction Stop
            Write-Host "    ✅ 已删除: $cp" -ForegroundColor Green
        }
    } catch {
        Write-Host "    ⚠️  删除失败: $cp — $_" -ForegroundColor Yellow
    }
}

# 3. 清理配置文件
Write-Host "[3/4] 处理配置文件..." -ForegroundColor Yellow
$configPath = "$env:USERPROFILE\.openclaw"
if (Test-Path $configPath) {
    if ($keepConfig) {
        Write-Host "    ✅ 保留配置文件: $configPath" -ForegroundColor Green
    } else {
        try {
            Remove-Item -Recurse -Force $configPath -ErrorAction Stop
            Write-Host "    ✅ 配置文件已删除: $configPath" -ForegroundColor Green
        } catch {
            Write-Host "    ⚠️  删除失败: $configPath — $_" -ForegroundColor Yellow
        }
    }
} else {
    Write-Host "    未找到配置文件，跳过" -ForegroundColor DarkGray
}

# 4. 验证
Write-Host "[4/4] 验证卸载结果..." -ForegroundColor Yellow
$remaining = @()
if (Test-Path "$env:APPDATA\npm\node_modules\openclaw") { $remaining += "npm 全局模块目录仍存在" }
try { if (Get-Command openclaw -ErrorAction Stop) { $remaining += "openclaw 命令仍可用" } } catch {}
if (Test-Path "$env:APPDATA\npm\openclaw.cmd") { $remaining += "openclaw.cmd 入口仍存在" }

if ($remaining.Count -eq 0) {
    Write-Host "    ✅ OpenClaw 已完全卸载" -ForegroundColor Green
} else {
    Write-Host "    ⚠️  以下残留需手动处理:" -ForegroundColor Yellow
    foreach ($r in $remaining) { Write-Host "       - $r" -ForegroundColor Yellow }
}

Write-Host ""
Write-Host "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" -ForegroundColor DarkGray
Write-Host ""
Write-Host "╔══════════════════════════════════════════════╗" -ForegroundColor Green
Write-Host "║  ✅ 卸载完成                                ║" -ForegroundColor Green
Write-Host "╚══════════════════════════════════════════════╝" -ForegroundColor Green
Write-Host ""

if ($keepConfig) {
    Write-Host "  📁 配置文件已保留在: $configPath" -ForegroundColor Cyan
    Write-Host "     下次重装时可继续使用原有配置" -ForegroundColor DarkGray
}

Write-Host ""
Write-Host "  以下未卸载（独立软件，如需移除请手动操作）：" -ForegroundColor DarkGray
Write-Host "  - Node.js: 控制面板 → 程序和功能 → 卸载" -ForegroundColor DarkGray
Write-Host "  - Git:     控制面板 → 程序和功能 → 卸载" -ForegroundColor DarkGray
Write-Host "  - npm:     随 Node.js 一起卸载" -ForegroundColor DarkGray
Write-Host ""
Write-Host "  按任意键退出..." -ForegroundColor Yellow
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
exit 0
