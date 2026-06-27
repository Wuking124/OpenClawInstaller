# 🦞 OpenClaw Windows 一键安装脚本 — 任务清单

> 创建时间：2026-06-26
> 目标用户：完全不懂技术的 Windows 小白
> 核心卖点：真正零门槛 + 终端实时翻译

---

## 📋 第一阶段：地基 + 环境检测 ✅ 已完成

| # | 任务 | 状态 | 摘要 |
|---|------|------|------|
| 1.1 | 创建 `install.ps1` 主脚本框架 | ✅ | 脚本头部含版本号 v0.1.0、MIT 许可证、全局配置变量、日志初始化、5个辅助函数（Write-Step/OK/Warn/Err、Test-Cmd、Get-CmdVer、Refresh-PathEnv、Pause-Exit） |
| 1.2 | 管理员权限检测模块 | ✅ | `#Requires -RunAsAdministrator` 强制要求，非管理员运行直接报错退出 |
| 1.3 | 系统兼容性检测 | ✅ | 检测 Win10 1809+ / Win11，读取 BuildNumber 对比最小版本号 17763，不满足则红色报错退出 |
| 1.4 | winget 可用性检测 | ✅ | `Test-Cmd winget` 检测，不可用时黄色警告 + 提示 Microsoft Store 安装 App Installer |
| 1.5 | Node.js 检测 + winget 静默安装 | ✅ | 先检测已安装版本，≥v22 跳过；否则 `winget install --silent` 静默装，失败则显示官网+国内镜像手动下载地址 |
| 1.6 | Git 检测 + winget 静默安装 | ✅ | 先检测已安装版本，无则 winget 静默装，失败标记为可选缺失（不影响核心功能） |
| 1.7 | PATH 环境变量刷新模块 | ✅ | 每次 winget 安装后执行 `Refresh-PathEnv`，读取 Machine+User PATH 合并到当前会话，另手动追加常见安装路径 |
| 1.8 | 环境检测汇总 | ✅ | 表格输出 node/npm/git/winget/系统 五项状态，绿色=通过 红色=缺失 黄色=可选缺失 |
| 1.9 | 暂停汇报机制 | ✅ | 第一阶段完成后输出完整摘要，exit 0=就绪 / exit 2=有缺陷，等待用户指令再继续 |
| 1.10 | Win10/Win11 版本检测 + 双路径安装 | ✅ | 检测 OS Caption 判断分支；Win11 有 winget → winget 静默装；Win10 无 winget → npmmirror 阿里镜像直链下载（Node.js msiexec /i /quiet + Git /VERYSILENT）；零 GitHub 依赖全走国内源；Win10 测试指南已输出到 Win10测试指南.md |

---

## 📋 第二阶段：OpenClaw 安装 ✅ 已完成

| # | 任务 | 状态 | 备注 |
|---|------|------|------|
| 2.1 | npm 切阿里镜像（`registry.npmmirror.com`） | ✅ | `npm config set registry` + 验证 |
| 2.2 | 检测是否有旧版 OpenClaw，有则询问是否覆盖 | ✅ | 三选项：[1]覆盖 [2]跳过 [Q]退出 |
| 2.3 | 安装 OpenClaw（npm install -g）+ 启动 onboard | ✅ | `$env:OPENCLAW_LOCALE="zh-CN"` 全程中文 |
| 2.4 | ~~终端实时翻译~~ | 🟢 不需要 | OpenClaw 内置 zh-CN.ts，设环境变量即全中文 |
| 2.5 | 安装过程错误捕获 + 常见坑自动修复 | ✅ | 3 步修复：清缓存→执行策略→重试指定镜像 |
| 2.6 | 配置向导前说明 + 中文引导 | ✅ | 解释 API Key/微信/QQ 绑定，提示可跳过 |

---

## 📋 第三阶段：配置引导 ✅ 已完成

| # | 任务 | 状态 | 备注 |
|---|------|------|------|
| 3.0 | 杀软检测+分支策略 | ✅ | 15进程×10款杀软, 4级策略 |
| 3.1 | 任务列表可视化 | ✅ | 8步进度条, Show-Progress实时刷新 |
| 3.2 | 安装路径告知 | ✅ | Report-Install: 装了啥+版本+路径 |
| 3.3 | 模型选择引导 | ✅ | 7家服务商+官网+有/没Key两分支 |
| 3.4 | 模型配置检查 | ✅ | 不写配置信任onboard, 豆包特殊警告 |
| 3.5 | OpenClaw修复模块 | ✅ | ≤2问题轻度修, >2彻底清理重装 |

---

## 📋 第四阶段：收尾 ✅ 已完成

| # | 任务 | 状态 | 备注 |
|---|------|------|------|
| 4.1 | 注册 Windows 开机自启 | ❌ | 已砍，用户需要自己搞 |
| 4.2 | 安装完成中文总结 | ✅ | 版本+路径+快速开始+链接 |
| 4.3 | 常见问题中文提示 | ✅ | 7条FAQ |

---

## 📋 第五阶段：辅助功能 ✅ 已完成

| # | 任务 | 状态 | 备注 |
|---|------|------|------|
| 5.1 | 安装日志记录 | ✅ | 已内含，日志写到 ~\openclaw-install-log.txt |
| 5.2 | 错误回退机制 | ✅ | 3步修复+轻度/重度分支 |
| 5.3 | CMD 引导脚本 `install.bat` | ✅ | 42行，右键管理员入口 |
| 5.4 | 卸载脚本 `uninstall.ps1` | ✅ | 121行，4步卸载，可选保留配置 |
| 5.5 | README.md | ✅ | ~100行，一行CDN安装 |
| 5.6 | GitHub 仓库+CDN 部署 | ✅ | Wuking124/OpenClawInstaller |

---

## 🔑 状态图例

| 符号 | 含义 |
|------|------|
| ⬜ | 待开始 |
| 🔄 | 进行中 |
| ✅ | 已完成 |
| ❌ | 已放弃/跳过 |
| ⚠️ | 遇到问题 |

---

> 最后更新：2026-06-27 — 🎉 全部完成！Phase 1-5 完毕，install.ps1 v1.0.0 (1244行)

---

## 🧪 Phase 3 语法验证

| 测试项 | 结果 | 详情 |
|--------|------|------|
| install.ps1 AST | ✅ | **0 错误，5411 tokens，15 个函数** |

---

## 🧪 沙盒测试结果（Win11 真机 — Phase 1）

| 测试项 | 结果 | 详情 |
|--------|------|------|
| 系统兼容性 | ✅ | Win11 Build 26200，远超最低要求 17763 |
| winget 检测 | ✅ | v1.28.240 可用 |
| Node.js 检测 | ✅ | v24.18.0 ≥ v22 要求，跳过安装 |
| npm 检测 | ✅ | v11.16.0 可用 |
| Git 检测 | ✅ | v2.54.0 可用，跳过安装 |
| PATH 刷新 | ✅ | Machine 638 字符 / User 400 字符 |
| 辅助函数 | ✅ | 7 个函数全部可用 |
| install.ps1 语法 | ✅ | **AST 解析：0 错误，1765 token** |
| 安装决策 | ✅ | 环境已就绪，Phase 2 可直接开始 |

**通过率：100%（9/9）**

## 🧪 Phase 2 语法验证

| 测试项 | 结果 | 详情 |
|--------|------|------|
| install.ps1 AST | ✅ | **0 错误，3429 tokens，831 行，8 个函数** |

**通过率：100%（1/1）**

## 🧪 Win10/Win11 分支模拟测试（test-win10-sim.ps1）

| 测试类别 | 结果 | 详情 |
|----------|------|------|
| OS 版本检测 | ✅ 10/10 | Win11(3种)/Win10(3种)/Server(2种)/Win7/Win8 全部识别正确 |
| Build 兼容性 | ✅ 6/6 | 边界值 17763、新版、旧版拦截全部正确 |
| winget 分支提示 | ✅ 3/3 | Win10→AppInstaller, Win11→MissingBuiltin, Unknown→Generic |
| Node.js 安装分支 | ✅ 6/6 | skip/winget/manual 三路径 + Win10/Win11 排列组合 |
| 真机检测 | ✅ | 真机 Win11 正确识别 |
| install.ps1 AST | ✅ | 0 errors, 1765 tokens |
| 关键变量 | ✅ 5/5 | $WindowsVersion/$WindowsTag/$wingetReady/$nodeReady/$gitReady |

**通过率：100%（32/32）**

⚠️ 模拟测试验证逻辑正确性，真实 Win10 兼容性需在 Win10 真机上实测。
