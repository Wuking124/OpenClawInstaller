# 🦞 OpenClaw Windows 一键安装脚本

[![MIT License](https://img.shields.io/badge/license-MIT-green)](LICENSE)
[![Windows](https://img.shields.io/badge/platform-Windows%2010%2F11-blue)]()

Windows 小白友好 — 右键以管理员身份运行，全自动装好 [OpenClaw](https://openclaw.ai)，只需手动填 API Key。

> 零 GitHub 依赖，全走国内源（阿里镜像 npmmirror），不被墙，不卡进度条。

---

## 🚀 一行命令安装（推荐）

在 PowerShell（管理员）中运行：

```powershell
irm https://cdn.jsdelivr.net/gh/Wuking124/OpenClawInstaller@main/install.ps1 | iex
```

## 📥 或者下载后运行

1. 下载 [install.bat](https://github.com/Wuking124/OpenClawInstaller/releases) + [install.ps1](https://github.com/Wuking124/OpenClawInstaller/releases) 到同一个文件夹
2. 右键 `install.bat` → **以管理员身份运行**
3. 等待 3-8 分钟，看到「安装完成」即可

---

## ✨ 功能

| 功能 | 说明 |
|------|------|
| 🔍 智能环境检测 | Win10/Win11 双分支，自动选择最优安装路径 |
| 🛡️ 杀软兼容 | 检测 10 款常见杀软，提前告知弹窗处理方案 |
| 📊 可视化进度 | 8 步进度条，实时刷新，每步清清楚楚 |
| 🔧 自动修复 | 安装失败自动 3 步修复：清缓存→执行策略→重试 |
| 🌐 50+ 模型 | 原生 OpenClaw 中文 interface，列出全部可用服务商 |
| 🗑️ 一键卸载 | 配套 uninstall.ps1，卸载不留残留 |

## 📦 安装内容

- **Node.js** v22+（地基，阿里镜像静默安装）
- **Git**（可选，阿里镜像静默安装）
- **OpenClaw** 最新版（npm 全局安装，阿里镜像）
- 全程无需浏览器、无需手动下载

---

## 🗑️ 卸载

```powershell
# 右键以管理员身份运行
.\uninstall.ps1
```

卸载时可选保留配置文件（API Key / 聊天记录），下次重装直接用。

---

## 📋 支持的杀毒软件

| 杀软 | 策略 |
|------|------|
| Windows Defender | 正常流程，无需处理 |
| 火绒安全 | 提前设执行策略，弹窗点允许 |
| 360 安全卫士 | 安装器切换被动模式，弹窗 2-3 次点允许 |
| 腾讯电脑管家 | 同 360 |
| 卡巴斯基 | 静默→被动安装，弹窗点信任 |
| McAfee | 同 360 |
| ESET NOD32 | 静默→被动安装 |
| 联想电脑管家 | 正常流程，弹窗点放行 |
| 金山毒霸 | 全保守模式，误报时点信任 |

---

## ❓ 常见问题

**Q: 双击脚本闪退？**
A: 右键 →「以管理员身份运行」，或者用 install.bat 启动。

**Q: 杀毒软件报毒？**
A: 正常误报。代码开源可审计，点「允许」即可。

**Q: 提示「无法加载文件」错误？**
A: 先执行 `Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned`

**Q: npm 全局模块装在 C 盘，能改吗？**
A: 不建议。改 npm prefix 会引起 PATH 混乱，OpenClaw 只占几十 MB。

**Q: 豆包/火山引擎 API Key 有但调不通？**
A: 豆包拿到 Key 后必须去「模型广场」手动开通模型权限！这是最容易漏的一步。

**Q: 怎么换模型？**
A: 运行 `openclaw onboard` 重新选择。

---

## 🏗️ 项目结构

```
├── install.ps1      主安装脚本（~1240 行，PowerShell 5.1 兼容）
├── install.bat      CMD 引导（右键管理员运行入口）
├── uninstall.ps1    一键卸载脚本
├── README.md        本文件
└── docs/            测试 & 开发文档
```

---

## 🔗 相关链接

| 链接 | 说明 |
|------|------|
| [OpenClaw 官网](https://openclaw.ai) | AI 聊天机器人框架 |
| [DeepSeek](https://platform.deepseek.com) | 国产低价模型 |
| [Kimi](https://platform.moonshot.cn) | 月之暗面长文本模型 |
| [通义千问](https://dashscope.aliyun.com) | 阿里云模型 |
| [豆包/火山引擎](https://console.volcengine.com/ark) | 字节跳动模型（需手动开权限） |

---

## 📄 许可证

MIT © 2026 大帅 (Wuking124)

---

> 🦞 10 块钱走量，交个朋友。
