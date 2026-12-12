# DotaFit

[中文](#中文) · [English](#english)

## 中文

为通过腾讯应用宝运行 Windows 版 Steam Dota 2 的刘海屏 MacBook 编写的两个本地助手。单独打开 Steam 不会触发切换。

| 助手 | 游戏启动 | 游戏退出 |
| --- | --- | --- |
| DotaFit | 查找同宽、同渲染宽度和同刷新率的 16:10 内屏模式 | 恢复之前的显示模式 |
| DotaQuiet | 尝试暂停已开启的通用控制和自动亮度 | 重新开启进入游戏前开启的项目 |

### MacBook 机型清单

截至 2026 年 12 月，按屏幕系列列出候选机型。实际取决于系统提供的显示模式、应用宝和游戏兼容性。芯片列中的 Pro 和 Max 指同代芯片。

| 系列 | 年份与芯片 | 验证情况 |
| --- | --- | --- |
| MacBook Pro 14 英寸 Liquid Retina XDR | 2021 M1 Pro / Max | M1 Pro（MacBookPro18,3）原版实测，Max 未测 |
| MacBook Pro 14 英寸 Liquid Retina XDR | 2023 M2 Pro / Max、M3 / Pro / Max，2024 M4 / Pro / Max，2025 M5，2026 M5 Pro / Max、M6 | 候选，未测 |
| MacBook Pro 16 英寸 Liquid Retina XDR | 2021 M1 Pro / Max，2023 M2 Pro / Max、M3 Pro / Max，2024 M4 Pro / Max，2026 M5 Pro / Max | 候选，未测 |
| MacBook Air 13.6 英寸 | 2022 M2，2024 M3，2025 M4，2026 M5 | 候选，未测 |
| MacBook Air 15.3 英寸 | 2023 M2，2024 M3，2025 M4，2026 M5 | 候选，未测 |
| MacBook Pro 14 和 16 英寸 PROLED XDR | M5 Pro / Max | 摄像头区域不同，实验性，未测 |

MacBook Neo、12 英寸 MacBook、Intel MacBook、M1 Air、13 英寸 M1 / M2 Pro 等没有刘海的机型无需此项修正。外接显示器不切换。DotaQuiet 独立工作，不依赖屏幕形状。

原版验证过 1800 × 1169 → 1800 × 1125 → 1800 × 1169。仓库版改为动态匹配，已编译，尚未在各机型上实测。下方分辨率仅为测试机示例。

核对机型可参考 Apple 的 [MacBook Pro](https://support.apple.com/en-us/108052)、[MacBook Air](https://support.apple.com/en-us/102869)、[M6 规格](https://support.apple.com/en-us/148300)、[PROLED XDR 规格](https://www.apple.com/macbook-pro/proled-xdr-display/specs/) 和 [MacBook Neo 规格](https://www.apple.com/macbook-neo/specs/)。

### 1. 安装腾讯应用宝、Steam 和 Dota 2

1. 在 Mac 上访问[腾讯应用宝官网](https://sj.qq.com/)，选择 **Mac 版**。打开下载的 DMG，将腾讯应用宝拖入“应用程序”。如果官网只提供 Windows 或手机版，请等待 Mac 版开放下载。
2. 从“应用程序”打开腾讯应用宝。搜索 **Steam**，安装支持 Windows 游戏的 PC 版，按提示完成 PC 应用引擎的安装。如果搜索不到，可尝试在应用宝中搜索 **Dota 2**，按页面提供的安装流程操作。不同版本的入口可能不同。
3. 在应用宝内打开 Steam，登录后从商店安装 Dota 2。首次运行到游戏主界面再退出。确认应用宝中有 Dota 2 快捷入口。仅安装原生 Mac 版 Steam 不会触发助手。
4. 打开应用宝里的 Steam → 库 → 右键 Dota 2 → 属性 → 通用 → 启动选项。先记下原有参数，移除冲突的 `-windowed` 和 `-noborder`，保留其他无关参数，添加 `-fullscreen`。完全退出游戏、Steam 和应用宝。

### 2. 防止画面被重复缩小

在访达按 **⌘⇧G**，依次前往以下文件夹。选中表中的应用，按 **⌘I** 打开“显示简介”。如果有 **Automatically size to fit onscreen** 或“缩放以适合内建摄像头下方区域”，先记下原状态，再取消勾选。没有该选项可跳过。

| 文件夹 | 需要检查的应用 |
| --- | --- |
| `/Applications/腾讯应用宝/` | Steam、Dota 2 |
| `~/Library/Application Support/com.tencent.yybmac/ExeEngineDownload/` | 腾讯应用宝-PC应用引擎（`wine-engine.app`） |

### 3. 安装 DotaFit

需要 macOS 和 Xcode 命令行工具。首次使用可在终端运行 `xcode-select --install` 并等待安装完成。用下面的命令下载源码，或[下载 ZIP](https://github.com/lixin0121/DotaFit/archive/refs/heads/main.zip) 解压后在终端进入解压目录，跳过前两行。

```sh
git clone https://github.com/lixin0121/DotaFit.git
cd DotaFit
bash setup.sh build
```

**只试用显示切换**，执行 `open build/DotaFit.app`。本次登录期间有效，不创建登录启动项。若要换成下面的安装方式，先退出游戏，在活动监视器中退出试用版 DotaFit。

**安装两个助手并登录自启**，执行 `bash setup.sh install`。仅为当前用户安装，无需 sudo。脚本不安装应用宝、Steam 或游戏，也不修改游戏配置。

### 4. 验证和卸载

从应用宝的 Dota 2 快捷入口启动。游戏视频选项选择全屏和可用的 **16:10** 分辨率。测试机使用 3600 × 2250，其他机器不必照抄。检查顶部比分、时间和两侧黑边。退出游戏后，桌面应恢复。助手没有主窗口，可在终端查看状态。

```sh
cd "$HOME/Library/Application Support/DotaFit"
cat status.txt
cat quiet-status   # 仅在启动 DotaQuiet 后存在
```

如果显示 `no matching mode`，请检查内屏是否提供同宽、同刷新率的 16:10 模式。如果没有状态文件，请确认助手已启动。若只有 Steam 启动，检查应用宝的 Dota 2 快捷入口是否已生成。

卸载前退出游戏，回到含有 `setup.sh` 的源码目录，执行 `bash setup.sh uninstall`。脚本保留状态文件。按需手动恢复第 1、2 步记录的设置。

### 适用范围


- 只识别应用宝的游戏标识 `com.tencent.yybmac.app.com.tencent.macexe.com.steampowered.steam.570`。原生 Steam 版本不触发。
- 只切换 macOS 报告顶部安全区的非镜像内屏。没有匹配模式时跳过。意外退出时可在系统设置的显示器页面手动恢复。
- DotaQuiet 依赖 macOS 私有框架，系统升级后可能失效。已测试两项原先关闭时保持关闭，原先开启时的恢复仍需验证。只需要显示功能时，可以仅构建并打开 `build/DotaFit.app`。
- 不修改 Wi-Fi、AWDL、通知或专注模式，不包含个人配置、账号信息或游戏资源。

---

## English

DotaFit keeps the Dota 2 scoreboard and clock below the MacBook camera housing. It targets the Windows Steam version launched through **Tencent App Store for Mac (腾讯应用宝)**. Opening Steam alone does not trigger it.

| Helper | On game launch | On exit |
| --- | --- | --- |
| DotaFit | Selects a 16:10 built-in display mode with matching logical width, pixel width and refresh rate | Restores the previous mode |
| DotaQuiet | Tries to turn off Universal Control and automatic brightness if enabled | Re-enables only the settings that were on before launch |

### 1. Install Tencent App Store, Steam and Dota 2

1. On your Mac, go to [Tencent App Store](https://sj.qq.com/) and choose the **Mac** download. Open the DMG and drag 腾讯应用宝 into Applications. If only Windows or mobile downloads appear, wait for Mac access.
2. Open 腾讯应用宝 from Applications. Search for **Steam**, install its Windows PC version and follow the prompts for the PC engine. If Steam is not listed, search for **Dota 2** and follow the installation flow if available. Menus vary by release.
3. Sign in to Steam inside 腾讯应用宝, install Dota 2 from the store and launch it once. Exit at the main menu. Check that 腾讯应用宝 now shows a Dota 2 shortcut. Native macOS Steam alone will not trigger these helpers.
4. In that Steam client, open **Library → Dota 2 → Properties → General → Launch Options**. Save your original options. Remove conflicting `-windowed` and `-noborder` flags, keep unrelated options and add `-fullscreen`. Quit the game, Steam and 腾讯应用宝.

### 2. Avoid extra scaling

In Finder press **⌘⇧G** to open each folder below. Select each app and press **⌘I**. Record the original setting, then uncheck **Automatically size to fit onscreen** or **Scale to fit below built-in camera** if shown.

| Folder | Apps to check |
| --- | --- |
| `/Applications/腾讯应用宝/` | Steam and Dota 2 |
| `~/Library/Application Support/com.tencent.yybmac/ExeEngineDownload/` | 腾讯应用宝-PC应用引擎 (`wine-engine.app`) |

### 3. Build and install

You need macOS and Xcode Command Line Tools. If needed, run `xcode-select --install` in Terminal and finish the installation first. Clone the repository below or [download the ZIP](https://github.com/lixin0121/DotaFit/archive/refs/heads/main.zip), extract it, enter the extracted folder in Terminal and skip the first two lines.

```sh
git clone https://github.com/lixin0121/DotaFit.git
cd DotaFit
bash setup.sh build
```

**Display-only trial** — Run `open build/DotaFit.app` for the current login session. To switch to the full installation, exit the game and quit the trial helper in Activity Monitor first.

**Both helpers at login** — Run `bash setup.sh install` as your regular user. No sudo is needed. The script installs two user LaunchAgents. It does not install Tencent App Store, Steam or Dota 2, or edit game settings.

### 4. Verify and uninstall

Launch Dota 2 from its shortcut in 腾讯应用宝. In the game’s video settings, use fullscreen and an available **16:10** resolution. The test machine used 3600 × 2250. Choose a mode your Mac offers. Check the top scoreboard, clock and side borders, then exit and confirm the desktop returns to its original height. Both helpers run without a main window.

```sh
cd "$HOME/Library/Application Support/DotaFit"
cat status.txt
cat quiet-status   # Only after DotaQuiet has started
```

If you see `no matching mode`, check whether the internal display offers a 16:10 mode at the same width and refresh rate. Missing status files can indicate the helpers did not start. If only Steam opens, check for the Tencent Dota 2 shortcut.

To uninstall, exit the game, return to the source folder containing `setup.sh` and run `bash setup.sh uninstall`. Status files remain. Restore any manual changes from steps 1 and 2 if desired.

### MacBook compatibility

As of December 2026. Candidate models depend on available display modes, Tencent engine support and game compatibility. Pro and Max denote variants of the same chip generation.

| Family | Year and chip | Test coverage |
| --- | --- | --- |
| 14-inch MacBook Pro, Liquid Retina XDR | 2021 M1 Pro / Max | Original build tested on M1 Pro (MacBookPro18,3). Max untested |
| 14-inch MacBook Pro, Liquid Retina XDR | 2023 M2 Pro / Max and M3 / Pro / Max, 2024 M4 / Pro / Max, 2025 M5, 2026 M5 Pro / Max and M6 | Untested candidates |
| 16-inch MacBook Pro, Liquid Retina XDR | 2021 M1 Pro / Max, 2023 M2 Pro / Max and M3 Pro / Max, 2024 M4 Pro / Max, 2026 M5 Pro / Max | Untested candidates |
| 13.6-inch MacBook Air | 2022 M2, 2024 M3, 2025 M4, 2026 M5 | Untested candidates |
| 15.3-inch MacBook Air | 2023 M2, 2024 M3, 2025 M4, 2026 M5 | Untested candidates |
| 14- and 16-inch MacBook Pro, PROLED XDR | M5 Pro / Max | Different camera area, experimental and untested |

MacBook Neo, 12-inch MacBook, Intel MacBooks, M1 Air and 13-inch M1 or M2 MacBook Pro do not need notch correction. DotaQuiet works independently of display shape.

The original build was tested at 1800 × 1169 → 1800 × 1125 → 1800 × 1169. The dynamic mode selector in this repository has been compiled but has not been tested on hardware.

Apple references — [MacBook Pro](https://support.apple.com/en-us/108052), [MacBook Air](https://support.apple.com/en-us/102869), [M6](https://support.apple.com/en-us/148300), [PROLED XDR](https://www.apple.com/macbook-pro/proled-xdr-display/specs/) and [MacBook Neo](https://www.apple.com/macbook-neo/specs/).

### Limits

- The trigger is `com.tencent.yybmac.app.com.tencent.macexe.com.steampowered.steam.570`.
- Only an unmirrored built-in display with a top safe-area inset is eligible. External displays are left alone. If no matching mode exists, switching is skipped. After an unexpected exit, restore the desktop manually in System Settings → Displays.
- DotaQuiet uses private macOS frameworks that may change. Both settings stayed off when initially disabled in testing. Restoration from an initially enabled state still needs verification.
- The helpers leave Wi-Fi, AWDL, notifications and Focus unchanged. This repository contains no personal settings, account data or game assets.
