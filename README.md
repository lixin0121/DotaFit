# DotaFit

为通过腾讯应用宝运行 Windows 版 Steam Dota 2 的刘海屏 MacBook 编写的两个本地助手。单独打开 Steam 不会触发切换。

| 助手 | 游戏启动 | 游戏退出 |
| --- | --- | --- |
| DotaFit | 查找同宽、同渲染宽度和同刷新率的 16:10 内屏模式 | 恢复之前的显示模式 |
| DotaQuiet | 尝试暂停已开启的通用控制和自动亮度 | 重新开启进入游戏前开启的项目 |

## MacBook 机型清单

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

## 使用

需要 macOS 和 Xcode 命令行工具。先退出游戏，在项目目录中运行以下命令。安装仅针对当前用户，会创建两个登录启动项，无需 sudo。

```sh
bash setup.sh build
bash setup.sh install
```

在访达中关闭应用宝 PC 引擎、应用宝版 Steam 和 Dota 2 的自动适配屏幕选项。测试时采用 Steam 启动参数 `-fullscreen` 和游戏分辨率 3600 × 2250。安装脚本不会改写 Steam 或游戏配置。

进入游戏后检查顶部比分和计时器，退出后检查桌面高度。运行状态保存在 `~/Library/Application Support/DotaFit/` 下的 `status.txt` 和 `quiet-status`。卸载前先退出游戏，再执行 `bash setup.sh uninstall`。卸载会保留状态文件。

## 适用范围

- 只识别应用宝的游戏标识 `com.tencent.yybmac.app.com.tencent.macexe.com.steampowered.steam.570`。原生 Steam 版本不触发。
- 只切换 macOS 报告顶部安全区的非镜像内屏。没有匹配模式时跳过。意外退出时可在系统设置的显示器页面手动恢复。
- DotaQuiet 依赖 macOS 私有框架，系统升级后可能失效。已测试两项原先关闭时保持关闭，原先开启时的恢复仍需验证。只需要显示功能时，可以仅构建并打开 `build/DotaFit.app`。
- 不修改 Wi-Fi、AWDL、通知或专注模式，不包含个人配置、账号信息或游戏资源。
