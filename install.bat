@echo off
REM ============================================================
REM  OpenClaw Windows 一键安装 — CMD 引导脚本
REM  用途: 右键"以管理员身份运行"此 .bat 文件，
REM        自动调起 install.ps1 完成全自动安装
REM  版本: v0.1.0
REM  作者: 大帅
REM  许可证: MIT
REM ============================================================

title OpenClaw 一键安装

echo.
echo ╔══════════════════════════════════════════════╗
echo ║  🦞 OpenClaw Windows 一键安装              ║
echo ╚══════════════════════════════════════════════╝
echo.
echo  正在启动安装脚本...

REM 获取 .bat 所在目录
cd /d "%~dp0"

REM 检查 install.ps1 是否存在
if not exist "%~dp0install.ps1" (
    echo.
    echo [错误] 找不到 install.ps1
    echo 请确保 install.ps1 和 install.bat 在同一个目录
    echo.
    pause
    exit /b 1
)

REM 启动 PowerShell 执行 install.ps1
REM -ExecutionPolicy Bypass: 绕过执行策略限制（适应小白）
REM -NoProfile: 不加载用户 PS 配置文件（加速启动）
REM -File: 指定脚本路径
powershell.exe -ExecutionPolicy Bypass -NoProfile -File "%~dp0install.ps1"

REM 如果 PowerShell 脚本异常退出，暂停让用户看到错误信息
if %ERRORLEVEL% NEQ 0 (
    echo.
    echo ══════════════════════════════════════════════
    echo  安装脚本退出码: %ERRORLEVEL%
    echo  如果安装失败，请截图上面的错误信息反馈
    echo ══════════════════════════════════════════════
    echo.
    pause
)
