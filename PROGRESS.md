# 🦞 OpenClaw 一键安装脚本 — 进度日志

> 此文件供 Claude 压缩上下文后恢复使用。每完成一步就更新。

---

## 📍 当前位置（锚点 - 上下文恢复用）

**Phase 1 ✅ → Phase 2 ✅ → Phase 3 ✅ → Phase 4 ✅ → Phase 5 ✅ 🎉 全部完成！**

**install.ps1**: 1244 行, v1.0.0, AST 0 错误, 5773 tokens, 15 个函数
**GitHub**: https://github.com/Wuking124/OpenClawInstaller
**CDN**: `irm https://cdn.jsdelivr.net/gh/Wuking124/OpenClawInstaller@main/install.ps1 | iex`

## 💥 关键发现

1. **OpenClaw 已内置中文** — `$env:OPENCLAW_LOCALE="zh-CN"` 即全中文，无需自建翻译
2. **onboard 已配最新模型** — DeepSeek→v4-flash, Kimi→k2.6, Qwen→3.5-plus，官方维护
3. **豆包必须手动开权限** — 注册→创建Key→模型广场开通→回来填Key，第3步最容易漏
4. **🆕 模型选择不阉割** — 删掉手写7家列表，原生onboard列50+全量模型，用户自选 (2026-06-27)

Phase 2: npm阿里镜像→旧版检测→npm install -g+3步修复→zh-CN→onboard
Phase 3: 进度条+杀软检测(10款)+安装报告+修复模块+原生onboard全量模型+豆包警告

### 双路径安装方案
```
Win11 有 winget → winget install --silent (原方案)
Win10 无 winget → npmmirror 阿里镜像直链下载 + msiexec /i /quiet 静默安装 (新方案)
```
- 零 GitHub 依赖，全走国内源，不怕被墙
- Node.js: npmmirror.com/mirrors/node/ → .msi 静默装
- Git: npmmirror.com/mirrors/git-for-windows/ → /VERYSILENT 静默装

---

## ✅ 已完成

### Phase 1：地基 + 环境检测（含 Win10/Win11 分支）

**产出**：`D:\任务工作台\install.ps1`（447 行，PowerShell） + `test-win10-sim.ps1`

**功能清单**：
- [x] 管理员权限检测（`#Requires -RunAsAdministrator`）
- [x] 欢迎界面（中文 ASCII art）
- [x] Win10/Win11/Server 版本检测 + 分支路由（$WindowsVersion/$WindowsTag）
- [x] 系统兼容性检测（Win10 1809+ / Win11，BuildNumber < 17763 退出）
- [x] winget 可用性检测（Win10 缺失→App Installer 商店+离线双指引，Win11 缺失→内置异常警告）
- [x] Node.js 检测：已有且 ≥v22 → 跳过；没有/版本低且有 winget → winget 静默装；无 winget → 手动下载指引（nodejs.org + npmmirror）
- [x] Node.js 安装失败兜底：显示官网+镜像下载地址
- [x] Git 检测：已有 → 跳过；有 winget → winget 静默装；无 winget → 手动下载提示
- [x] Git 安装失败兜底：标记为可选缺失，不阻塞流程
- [x] PATH 刷新：每次 winget 安装后执行，Machine+User PATH 合并到当前会话
- [x] 手动追加常见安装路径（`Program Files\nodejs`、`Program Files\Git\cmd` 等）
- [x] 环境检测汇总表格（系统版本/node/npm/git/winget 五项）+ 分支信息
- [x] 暂停等待用户指令（exit 0=就绪 / exit 2=缺陷）

**日志**：所有操作同时写入 `~\openclaw-install-log.txt`

---

### Phase 2：OpenClaw 安装 + 中文配置向导

**产出**：追加 254 行到 `install.ps1`（总 831 行）

**功能清单**：
- [x] 2.1 npm 切阿里镜像 — `npm config set registry https://registry.npmmirror.com/` + 验证
- [x] 2.2 旧版检测 — 三选项 [1]覆盖(推荐) [2]跳过 [Q]退出，同时检查全局命令和 npm 模块目录
- [x] 2.3 安装 OpenClaw — `npm install -g openclaw` + 双重验证（全局命令 + .bin 目录）
- [x] 2.5 错误自动修复 — 3步流程：清npm缓存→设PS执行策略→重试指定阿里镜像；失败则显示手动方案
- [x] 2.4 中文配置向导 — 设置 `$env:OPENCLAW_LOCALE="zh-CN"` + 显示 API Key/微信/QQ 绑定说明 + `openclaw onboard`（交互式接管终端）
- [x] Phase 2 完成汇报

**设计决策**：
- Phase 1 不再 `exit`，改为按 Enter 继续 Phase 2（真正全自动）
- 使用全局安装 (`npm install -g`) 而非 `npx`，方便后续 `openclaw` 命令直接使用
- onboard 交互式直接接管终端，用户跟着中文提示操作
- 旧版检测同时查 `openclaw` 命令和 npm 全局模块目录，避免漏检

---

### Phase 4：收尾 — 安装总结 + FAQ

**产出**：install.ps1 增至 1244 行

**功能清单**：
- [x] 安装完成总结 — 列出 Node.js/npm/Git/OpenClaw 版本+全部路径
- [x] 快速开始指引 — `openclaw` / `openclaw onboard` / `openclaw --help`
- [x] 7 条 FAQ — 闪退/杀软误报/执行策略/C盘路径/豆包权限/换模型/卸载
- [x] 有用链接汇总 — OpenClaw 官网、GitHub、各大模型服务商
- [x] C盘路径明确告知

---

### Phase 5：发布辅助

**产出**：`install.bat`（42行）+ `uninstall.ps1`（121行）+ `README.md`（~100行）

**功能清单**：
- [x] install.bat — CMD 引导，`powershell -ExecutionPolicy Bypass -File install.ps1`
- [x] uninstall.ps1 — 4 步卸载，可选保留 ~/.openclaw 配置文件夹
- [x] README.md — 一行 CDN 安装、功能表、杀软兼容表、FAQ、项目结构
- [x] .gitignore — PS/Windows/npm/IDE 忽略规则
- [x] GitHub 仓库 https://github.com/Wuking124/OpenClawInstaller

---

## 🧪 最终语法验证

| 文件 | AST | Tokens | 行数 |
|------|-----|--------|------|
| install.ps1 | ✅ 0 错误 | 5773 | 1244 |
| uninstall.ps1 | ✅ 0 错误 | 526 | 121 |

---

## 🧪 沙盒测试结果（Win11 真机）

**时间**：2026-06-26
**环境**：大帅的真实 Win11 Build 26200
**结果**：**9/9 全部通过，100%**

| 测试 | 数据 |
|------|------|
| 系统 | Win11 家庭中文版 Build 26200 |
| winget | v1.28.240 |
| Node.js | v24.18.0（已满足，会跳过安装） |
| npm | v11.16.0 |
| Git | v2.54.0（已满足，会跳过安装） |
| PATH | Machine 638 字符 / User 400 字符 |
| install.ps1 语法 | AST 0 错误，1765 token |

## 🧪 Win10/Win11 分支模拟测试

**脚本**: `test-win10-sim.ps1`
**结果**: **32/32 全部通过，100%**
**覆盖**: OS检测(10) / Build兼容(6) / winget分支(3) / Node安装分支(6) / 真机(1) / AST(1) / 变量(5)
**限制**: 模拟验证逻辑正确性，真实 Win10 兼容性需在 Win10 真机上实测

---

## ⚠️ 踩坑记录

### 坑 1：PowerShell 5.1 编码（严重）
- **现象**：PowerShell 5.1 读取纯 UTF-8（无 BOM）文件时，中文注释全部变乱码，导致语法错误
- **错误信息**：`字符串缺少终止符`、`Missing closing '}'`
- **根因**：Windows PowerShell 5.1 默认按 ANSI（中文环境=GBK）读取脚本，不认纯 UTF-8
- **解决**：所有 `.ps1` 文件必须用 **UTF-8 with BOM** 编码保存
- **操作**：`[System.IO.File]::WriteAllText($path, $content, [System.Text.UTF8Encoding]::new($true))`

### 坑 2：PowerShell 语法限制
- PowerShell 5.1 没有 `&&`、`||`、三元运算符 `?:`、null 合并 `??`
- 必须用 `if/else` 替代，变量赋值不能内联条件表达式
- 工具调用时必须注意错误输出不要被 `2>&1` 污染（会触发 NativeCommandError）

### 坑 3：winget 安装后 PATH 不立即生效
- winget `--silent` 安装后，当前 PS 会话的 `$env:Path` 不会自动更新
- 解决：手动 `[Environment]::GetEnvironmentVariable()` 读取 Machine+User PATH 写回 `$env:Path`
- 额外兜底：手动检测并追加常见安装路径（`Program Files\nodejs`）

---

## 📂 当前文件清单

```
D:\任务工作台\
├── install.ps1         1244 行  主安装脚本（Phase 1-4 全部集成）
├── install.bat         42 行    CMD 引导脚本（右键管理员入口）
├── uninstall.ps1       121 行   一键卸载脚本
├── README.md           ~100 行  项目说明+一行 CDN 安装
├── .gitignore                     Git 忽略规则
├── TASKS.md                     任务清单 + 测试结果
├── PROGRESS.md                  本文件（进度日志 + 踩坑 + 恢复指南）
├── PENDING.md                   未完成工作清单
├── test-dryrun.ps1              沙盒测试脚本（真实环境检测）
├── test-win10-sim.ps1           Win10/Win11 分支模拟测试（32 项）
├── Win10测试指南.md             Win10 真机测试教程
└── 杀软兼容性测试计划.md        杀软测试方案
```

---

## 🎯 Phase 2（已简化 — 因 OpenClaw 内置 zh-CN）

1. **2.1** npm 切阿里镜像 — `npm config set registry https://registry.npmmirror.com/`
2. **2.2** 检测旧版 OpenClaw → 询问覆盖/跳过
3. **2.3** 执行 `$env:OPENCLAW_LOCALE="zh-CN"; npx openclaw onboard` — 已是中文！
4. **2.4** ~~终端实时翻译~~ 不需要了，onboard 已输出中文
5. **2.5** 常见错误自动修复 — PS 执行策略、spawn ENOENT 等

---

## 📋 全局架构（最终目标）

```
用户右键管理员运行 install.ps1
  │
  ├─ Phase 1 ✅ 地基 + Win10/Win11 分支
  │   ├── 检测系统版本 → Win10 / Win11 / Server
  │   ├── Win10 分支：winget 缺失 → App Installer 指引
  │   ├── Win11 分支：winget 内置，直接继续
  │   ├── 装 Node.js（winget --silent 或手动指引）
  │   ├── 装 Git（winget --silent 或手动指引，可选）
  │   └── 环境汇总 → 暂停报告
  │
  ├─ Phase 2 ✅ 安装 OpenClaw
  │   ├── npm 切阿里镜像
  │   ├── 旧版检测（覆盖/跳过/退出）
  │   ├── npm install -g openclaw（含 3 步错误修复）
  │   ├── 设置 zh-CN 环境变量
  │   └── openclaw onboard 中文配置向导
  │
  ├─ Phase 3 ✅ 配置引导 + 可视化
  │   ├── 任务进度条（8步，实时刷新）
  │   ├── 杀软检测（10款/4级策略）
  │   ├── 安装路径报告（Node.js/Git/OpenClaw）
  │   ├── 修复模块（轻度修/彻底清）
  │   ├── 原生 onboard 全量模型（50+家不阉割）
  │   └── 豆包权限警告
  │
  ├─ Phase 4 ✅ 收尾
  │   ├── 安装完成总结（清单+路径+版本+快速开始）
  │   └── 常见问题 FAQ（7 条）
  │
  └─ Phase 5 ✅ 发布
      ├── install.bat（CMD 引导）
      ├── uninstall.ps1（一键卸载）
      ├── README.md（一行 CDN 安装）
      └── GitHub 仓库+CDN 部署
```

---

## 🔗 相关链接

| 内容 | 链接 |
|------|------|
| IMA 笔记 | 笔记 ID: `7476263719562081`，标题"OpenClaw 一键安装脚本项目调研记录" |
| 竞品 1 | `github.com/miaoxworld/OpenClawInstaller`（1.7k⭐，Shell，不支持 Win） |
| 竞品 2 | `github.com/mf-yang/openclaw-cn`（4.7k⭐，npm 包，需手动装 Node.js） |
| 记忆文件 | `C:\Users\陆生\.claude\projects\C--Users---\memory\openclaw-installer-project.md` |
