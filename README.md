# MacGameNoNotch

[中文](#中文) · [English](#english)

## 中文

刘海屏 MacBook 的菜单栏小工具：**一个全局开关**，把内屏切到**点对点的 16:10** 模式（14 寸 MacBook Pro：1512 × 945 HiDPI，像素 3024 × 1890 = 屏幕原生宽度，去掉刘海那一条），游戏画面不再被摄像头区域挡住，1:1 不缩放，最锐利也最省显卡。适用于任何游戏：原生 macOS 游戏，以及通过 Wine 运行的 Windows 游戏（腾讯应用宝、CrossOver、Whisky 等）。

- 开启期间，若有程序把分辨率改回，会自动切回。
- 关闭时恢复原来的桌面分辨率。
- 防卡死：若 20 秒内被改回 3 次，说明有程序在和它抢，开关自动关闭，保留对方的设置。

### 安装

需要 Xcode 命令行工具（`xcode-select --install`）。

```sh
git clone https://github.com/lixin0121/MacGameNoNotch.git
cd MacGameNoNotch
bash setup.sh install     # 构建，装到「应用程序」并设为登录项，无需 sudo
```

装好后 `/Applications/MacGameNoNotch.app` 可以从启动台、Spotlight、访达打开；它只在菜单栏显示图标，不占 Dock。已在运行时再次打开会弹出它的菜单；从菜单「退出」后，再打开一次即可。

`bash setup.sh build` 只构建到 `build/`；`bash setup.sh uninstall` 卸载。

### 使用

| 操作 | 方式 |
| --- | --- |
| 开 / 关 | 菜单栏显示器图标 →「强制 16:10（避开刘海）」，或全局快捷键 **⌃⌥⌘G** |
| 命令行 | `/Applications/MacGameNoNotch.app/Contents/MacOS/MacGameNoNotch toggle`（或 `on` / `off`，可接入快捷指令） |
| 目标分辨率 | 菜单 →「目标分辨率」：默认「自动：点对点 16:10」（像素宽 = 屏幕原生宽度；没有时退回与桌面同宽的 16:10），也可选任意内屏模式，点对点的模式会标出 |
| 登录自启 | 菜单 →「登录时启动」 |

开启时图标带锁。状态在 `~/Library/Application Support/MacGameNoNotch/status.txt`，被改回的记录在同目录 `log.txt`。

### 让游戏用上 16:10（通用做法）

顺序很重要：**先按 ⌃⌥⌘G 打开开关，再启动游戏**，玩完再按一次。

1. **游戏设为无边框窗口（Borderless / Fullscreen Windowed）**，分辨率选 16:10 模式的像素尺寸（例如 3024 × 1890）。无边框窗口直接铺满切换后的桌面，不会再去改分辨率。
2. **尽量不要用独占全屏（Exclusive Fullscreen）**。独占全屏会让游戏或 Wine 自己切分辨率，常常切回带刘海的模式，和开关互相抢，严重时整机卡死。
3. **Windows 游戏（Wine 系）还要打开 Wine 的 Retina 模式**。Wine 默认把 Windows 像素当作 macOS 点，游戏只能以一半分辨率渲染再放大，画面发糊。完全退出游戏、Steam 和启动器（确认没有 `wineserver` 进程）后运行：

   ```sh
   bash setup.sh wine-retina                       # 默认：腾讯应用宝的 Wine 引擎
   bash setup.sh wine-retina "<Wine 前缀路径>"      # 其他：CrossOver / Whisky 的 Bottle 目录、~/.wine 等
   ```

   脚本会先备份 `user.reg`，再在 `[Software\\Wine\\Mac Driver]` 中写入 `"RetinaMode"="y"`。手动改也可以：用文本编辑打开前缀里的 `user.reg`，在该段末尾加这一行（必须在 Wine 全部退出时改，否则会被覆盖）。CrossOver 的 Bottle 设置里通常也有「高分辨率模式」开关，效果相同。
4. 若游戏有「使用 Retina / 高 DPI」之类选项，原生游戏应打开它。

### 示例：腾讯应用宝里的 Dota 2（M1 Pro 14 英寸实测）

1. 安装[腾讯应用宝 Mac 版](https://sj.qq.com/)，在其中安装 Steam（PC 版），登录后安装 Dota 2，运行一次到主界面后退出。
2. `bash setup.sh install` 安装本工具。
3. 完全退出 Dota 2、Steam 和应用宝，然后二选一：
   - **自动**：`bash setup.sh dota`（打开 Retina 模式 + Dota 2 设为无边框窗口，宽度取屏幕原生像素宽，例如 3024 × 1890，自动备份）。也可以用 `DOTA_WIDTH=<像素宽> bash setup.sh dota` 指定。
   - **手动**：`bash setup.sh wine-retina`（或按上文手动改 `user.reg`），然后按 ⌃⌥⌘G、启动游戏 → 设置 → 视频：显示模式选**无边框窗口**，分辨率 **3024 × 1890**。Steam 启动选项里不要有 `-fullscreen`；如果分辨率老被游戏改掉，可加 `-w 3024 -h 1890 -noborder` 固定。
4. 以后每次：**先按 ⌃⌥⌘G，再从应用宝启动 Dota 2**。

实测结论：3600 × 2250 **独占全屏**多次导致整机卡死；独占全屏 1800 × 1125 不卡但模糊；无边框窗口 + Retina 模式清晰、避开刘海、不卡。最早用的 3600 × 2250（与桌面同宽的缩放模式）要先渲染再缩小到 3024 宽，比点对点的 3024 × 1890 多渲染约 42% 像素。

仓库另附 **DotaQuiet**：Dota 2（应用宝版）运行时尝试暂停通用控制和自动亮度，退出后恢复。它依赖 macOS 私有框架，系统升级后可能失效。

### 适用范围

- 只切换非镜像内屏（无内屏时为主显示器），外接显示器不受影响。
- 「自动」优先选点对点 16:10，其次是与当前桌面同宽的 16:10；都没有时在菜单中手动选。
- 意外退出时，可在系统设置 → 显示器手动恢复。
- 不包含个人配置、账号信息或游戏资源。

---

## English

A menu bar utility for notched MacBooks: **one global switch** puts the built-in display into a **point-to-point 16:10** mode (14-inch MacBook Pro: 1512 × 945 HiDPI, 3024 × 1890 pixels = the panel's native width minus the notch strip) so games are not covered by the camera housing and render 1:1: sharpest, and cheapest for the GPU. It works with any game: native macOS games and Windows games under Wine (腾讯应用宝 / Tencent App Store, CrossOver, Whisky and others).

- While on, any change back by another program is undone.
- Turning it off restores the desktop mode.
- Hang protection: if the mode is changed back 3 times within 20 seconds, something is fighting it, so the switch turns itself off and leaves the other program's mode in place.

### Install

Requires Xcode Command Line Tools (`xcode-select --install`).

```sh
git clone https://github.com/lixin0121/MacGameNoNotch.git
cd MacGameNoNotch
bash setup.sh install     # builds, puts it in /Applications, starts at login; no sudo
```

`/Applications/MacGameNoNotch.app` then opens from Launchpad, Spotlight or Finder. It lives in the menu bar only (no Dock icon). Opening it again while it runs pops up its menu; after “退出” from the menu, just open it again.

`bash setup.sh build` only builds into `build/`; `bash setup.sh uninstall` removes it.

### Usage

| Action | How |
| --- | --- |
| On / off | Menu bar display icon → “强制 16:10（避开刘海）”, or the global shortcut **⌃⌥⌘G** |
| Command line | `/Applications/MacGameNoNotch.app/Contents/MacOS/MacGameNoNotch toggle` (or `on` / `off`, handy for Shortcuts) |
| Target mode | Menu → “目标分辨率”: automatic point-to-point 16:10 by default (pixel width = panel width; falls back to 16:10 at the desktop width), or any built-in display mode; 1:1 modes are marked |
| Start at login | Menu → “登录时启动” |

The icon shows a lock while on. Status is in `~/Library/Application Support/MacGameNoNotch/status.txt`; mode changes it had to undo are logged in `log.txt`.

### Getting a game into 16:10 (general recipe)

Order matters: **press ⌃⌥⌘G first, then launch the game**; press it again when done.

1. **Use borderless window (Fullscreen Windowed)** at the pixel size of the 16:10 mode (e.g. 3024 × 1890). A borderless window simply fills the switched desktop and never changes the resolution itself.
2. **Avoid exclusive fullscreen.** It makes the game or Wine change the mode on its own, often back to the notched one, fighting the switch and in the worst case hanging the Mac.
3. **For Windows games under Wine, turn on Wine's Retina mode.** By default Wine treats Windows pixels as macOS points, so games render at half resolution and get stretched. Quit the game, Steam and the launcher (no `wineserver` process left), then run:

   ```sh
   bash setup.sh wine-retina                     # default: 腾讯应用宝's Wine engine
   bash setup.sh wine-retina "<Wine prefix>"     # others: a CrossOver/Whisky bottle folder, ~/.wine, …
   ```

   The script backs up `user.reg` and writes `"RetinaMode"="y"` under `[Software\\Wine\\Mac Driver]`. To do it by hand, add that line to the section in the prefix's `user.reg` while Wine is fully closed. CrossOver bottles usually also expose a “High Resolution Mode” setting with the same effect.
4. Native games with a “Retina / high DPI” option should have it enabled.

### Example: Dota 2 in 腾讯应用宝 (tested on 14-inch M1 Pro)

1. Install [腾讯应用宝 for Mac](https://sj.qq.com/), install Steam (PC version) inside it, sign in, install Dota 2, launch it once to the main menu and quit.
2. Install this tool with `bash setup.sh install`.
3. Quit Dota 2, Steam and 腾讯应用宝 completely, then either:
   - **Automatic**: `bash setup.sh dota` (Retina mode + Dota 2 borderless window at the panel's native pixel width, e.g. 3024 × 1890, with backups). Override with `DOTA_WIDTH=<pixel width> bash setup.sh dota`.
   - **Manual**: `bash setup.sh wine-retina` (or edit `user.reg` as above), then press ⌃⌥⌘G, launch the game → Settings → Video: **Borderless Window**, **3024 × 1890**. Keep `-fullscreen` out of the Steam launch options; if the game keeps resetting the size, add `-w 3024 -h 1890 -noborder`.
4. Every time after that: **press ⌃⌥⌘G, then launch Dota 2 from 腾讯应用宝**.

Findings: 3600 × 2250 **exclusive fullscreen** hung the whole Mac several times; exclusive 1800 × 1125 works but is blurry; borderless with Retina mode is sharp, clears the notch and does not hang. The earlier 3600 × 2250 (the scaled mode at desktop width) is rendered larger and shrunk to 3024 wide: about 42% more pixels than point-to-point 3024 × 1890.

The repository also ships **DotaQuiet**, which pauses Universal Control and automatic brightness while Dota 2 (Tencent build) runs and restores them afterwards. It uses private macOS frameworks that may change.

### Limits

- Only the unmirrored built-in display (or the main display if there is none) is switched; external displays are left alone.
- Automatic mode needs a 16:10 mode with the same logical and pixel width as the desktop; otherwise pick one from the menu.
- After an unexpected exit, restore the resolution in System Settings → Displays.
- This repository contains no personal settings, account data or game assets.
