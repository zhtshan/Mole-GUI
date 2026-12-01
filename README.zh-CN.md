<div align="center">

<img src="docs/icon.png" width="128" alt="Burrow 图标" />

# Burrow

[English](README.md) · **简体中文**

**免费、开源的 Mac 清理工具。** 为 [Mole](https://github.com/tw93/Mole) 打造的原生 SwiftUI 应用：
清理缓存、连同残留一起卸载应用、可视化磁盘占用、实时查看 Mac 的健康状况。

<sub>Burrow 是 Mole 命令行工具的独立社区图形界面（即本仓库 Mole-GUI），与官方的 Mole for Mac 应用
（<a href="https://mole.fit">mole.fit</a>）以及其他任何名为 Burrow 的应用均无关联。</sub>

[![Release](https://img.shields.io/github/v/release/zhtshan/Mole-GUI?color=7a4dff)](../../releases/latest)
[![Downloads](https://img.shields.io/github/downloads/zhtshan/Mole-GUI/total?color=e0359b)](../../releases)
[![License: GPL-3.0](https://img.shields.io/badge/license-GPL--3.0-2fa37a)](LICENSE)
[![macOS 26+](https://img.shields.io/badge/macOS-26%2B-111?logo=apple)](#安装)
[![Stars](https://img.shields.io/github/stars/zhtshan/Mole-GUI?style=flat&color=ff6a2b)](../../stargazers)

**⬇ 下载：[Apple 芯片](../../releases/latest/download/Burrow-arm64.dmg) · [Intel](../../releases/latest/download/Burrow-x86_64.dmg) · [通用版](../../releases/latest/download/Burrow-universal.dmg)** · [49 秒完整演示](../../releases/download/v0.4.1/demo.mp4) · [更新内容](../../releases/latest)

<img src="docs/demo.gif" width="880" alt="17 秒看懂 Burrow：实时健康状态、清理、已删除应用的残留、系统维护、磁盘地图、瘦身应用" />

</div>

## Burrow 与同类工具

| | **Burrow** | Mole for Mac | CleanMyMac |
|---|---|---|---|
| 价格 | **免费** | $19 | 付费订阅 |
| 源代码 | **开源，GPL-3.0** | 未公开 | 闭源 |
| 清理引擎 | Mole 命令行，原样内置 | Mole | 自研 |
| 删除方式 | 经过 Mole 的安全检查，或移到废纸篓 | Mole | 自有规则 |

无需账号，没有广告，不收集任何数据。Burrow 是社区项目，与 Mole 及 tw93 无关联。Mole 官方的原生应用是
[Mole for Mac](https://mole.fit/)；如果 Burrow 对你有帮助，也请考虑支持 Mole 的作者。

## 为什么做 Burrow

Mole 很出色，但它运行在终端里，官方应用又是付费的。Burrow 在同一个引擎之上加了一个原生
SwiftUI 窗口。清理、卸载、优化、瘦身以及删除全部构建文件夹都交给 Mole 执行，因此它的安全检查、
保护规则和优先移到废纸篓的删除方式依然生效。少数由 Burrow 自己删除的内容（安装包、单个构建文件夹、
你在磁盘地图里选中的项目）都会移到废纸篓。

## 功能一览

| 页面 | Mole 命令 | 功能 |
|---|---|---|
| 概览 | `mo status --watch` | 实时可用空间、健康评分、CPU、内存、电池、网络、最忙的进程 |
| 清理 | `mo clean` | 按类别预览（dry run），然后一键清理（系统缓存可选，以原生方式输入密码） |
| 卸载 | `mo uninstall` | 列出所有应用及大小，可多选，预览残留，移到废纸篓或永久删除；**已删除应用的残留**：已经不在的应用留下的缓存、日志、网页数据和设置，按应用分组，移到废纸篓。在任何地方（访达、程序坞）删除应用后，屏幕顶部会立刻弹出面板，提示清理它的残留 |
| 优化 | `mo optimize` | 待执行的维护步骤和性能诊断 |
| 磁盘地图 | `mo analyze --json` | 可逐层深入的矩形树图，可在访达中显示、移到废纸篓 |
| 项目 | `mo purge` | 按项目分组的构建文件夹，可全部删除或选择删除 |
| 安装包 | （原生实现，扫描与 `mo installer` 相同的文件夹） | 旧的 `.dmg`、`.pkg`、`.iso`、`.xip` 文件，移到废纸篓 |
| 瘦身应用 | `mo slim` | 通用应用中的 Intel 代码，可选择要瘦身的应用 |
| 历史 | `mo history --json` | 每一次运行及其改动 |
| 设置 | 配置文件、`mo touchid` | 受保护路径、项目扫描文件夹、sudo 使用 Touch ID、删除应用后的提示、登录时打开 |

每次扫描都是 Mole 的 dry run，你切换到其他页面时它也会继续进行；侧边栏会标出仍在扫描的页面，
页面上显示 Mole 目前已找到的内容。结果在多次启动之间保留：页面会立即显示上次的结果，不会自行重新扫描。
启动时，缺失或超过六小时的结果会在后台逐个重新检查；随时按 ⌘R 重新扫描。

真正执行操作时（清理、瘦身、卸载、优化），界面显示实时进度而不是终端：已释放的空间、Mole 当前在做什么、
每一步完成的情况，点一下即可查看 Mole 自己的日志。Mole 的提问（你的密码、最后的确认）会变成原生按钮。

### 快捷键

| 按键 | 作用 |
|---|---|
| ⌘1 … ⌘9、⌘, | 前往某个页面 |
| ⌘R | 重新扫描（或停止正在进行的扫描） |
| ⌘F | 搜索应用（卸载页） |
| Esc | 清除选择 |
| Return | 回答 Mole 提示中高亮的选项 |

`Burrow -startPage clean` 可直接打开某个页面，方便截图。

## 安装

按你的 Mac 选择 DMG：`Burrow-arm64.dmg`（Apple 芯片）、`Burrow-x86_64.dmg`（Intel）或
`Burrow-universal.dmg`（两者通用，体积更大）。每个版本都会自动更新为同一种版本。

Burrow 采用 ad-hoc 签名（未经公证），因此 macOS 会拦截两次：一次在打开 DMG 时
（"Burrow-arm64.dmg 未打开"），一次在首次启动应用时。每次都先点 **完成**，然后打开
**系统设置 → 隐私与安全性**，点 **仍要打开**。也可以在终端里跳过这两个对话框：

1. 从 [Releases](../../releases) 下载对应的 DMG 并解除隔离（以 Apple 芯片版为例）：
   ```bash
   xattr -d com.apple.quarantine ~/Downloads/Burrow-arm64.dmg
   ```
2. 打开它，把 Burrow 拖到"应用程序"，然后解除应用的隔离：
   ```bash
   xattr -dr com.apple.quarantine /Applications/Burrow.app
   ```

之后的更新无需重复这些步骤。

需要 macOS 26 或更高版本，支持 Apple 芯片和 Intel。

Burrow 会自动更新：每天检查一次 GitHub releases（[Sparkle](https://sparkle-project.org)，
EdDSA 签名），并在你退出时安装新版本。**Burrow → 检查更新…** 可立即检查。0.4.0 之前的版本需要手动下载一次。

## 不留痕迹

Mole 内置在应用里（`Contents/Resources/mole`），不会向系统安装任何东西。
Mole 把设置和日志保存在 `~/.config/mole`、`~/.cache/mole` 和 `~/Library/Logs/mole`。
卸载时像其他 Mac 应用一样把 Burrow 拖到废纸篓即可。剩下的内容（它的偏好设置和缓存的扫描结果，
以及上面提到的 Mole 文件夹）任何清理工具的残留扫描（包括 Mole 自己）都能找到。

## 构建

只需要 Xcode 命令行工具（不需要 Xcode）：

```bash
swift test
scripts/bundle.sh     # → build/Burrow.app（arm64；传 x86_64 或 universal 构建其他版本）
scripts/dmg.sh        # → build/Burrow-arm64.dmg
scripts/release-build.sh   # → build/release：三个版本的 dmg、zip 和 appcast
BURROW_SLOW_TESTS=1 swift test --filter uninstallPreview   # 在终端中驱动一次真实的 Mole dry run
```

Mole 引擎内置在 `Vendor/mole`（版本见 `Vendor/mole/VERSION`）。`scripts/update-mole.sh`
会把它替换为 Mole 的最新 release；一个 workflow 每天运行三次，并发布对应版本的 Burrow。

## 许可证

GPL-3.0，与 Mole 相同。Mole © tw93 及贡献者；源代码见
[github.com/tw93/Mole](https://github.com/tw93/Mole)（内置的 `analyze-go` 和 `status-go`
二进制文件是 Mole 官方发布的 arm64 和 Intel 构建，已对照其 `SHA256SUMS` 校验，版本与
`Vendor/mole/VERSION` 一致）。
