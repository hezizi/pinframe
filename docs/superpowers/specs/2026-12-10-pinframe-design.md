# 定影 Pinframe 设计文档

- 日期：2026-12-10
- 状态：待确认
- 版本：1.0.0

## 1. 要做什么，为什么

定影是一个独立的 macOS 菜单栏截图工具。按 PrtSc 时画面先定格，在定格的画面上框选一块，截下来变成一张浮在普通窗口之上的贴图，固定在屏幕上。贴图可以拖动、缩放，右键可以保存或删除。

这个功能先做在声影（Echoframe）里，后来决定拆成单独的 app。声影里的截图代码已经全部撤掉，声影回到 1.0.0。定影是**独立的仓库和独立的 Xcode 工程**，不和声影共用代码。需要的代码从声影复制过来，以后两边各自维护。

名字：

- 定：按下 PrtSc，画面定格，截下的图固定在屏幕上。
- 影：和声影同一个字，看得出是一家。摄影里「定影」就是把影像固定下来的那一步。
- Pinframe：pin + frame，和 Echoframe 同一个词尾。

## 2. 目标、不做的、做了也算失败的

### 目标

1. 全局快捷键 **PrtSc**（Mac 上是 F13），菜单里有「截图贴图…」，按 PrtSc 和点这个菜单项效果一样。
2. 按下 PrtSc 的那一刻先拍下所有屏幕，然后在**定格的画面**上框选。所以弹出菜单、悬停提示、视频画面都能截到。
3. 框选操作和声影录屏一样：拖框、拖四个角调大小、在框里拖动整体移动、点一下不拖就选中整块屏幕。
4. 确认后，选区变成一张贴图，出现在截图原来的位置，大小和原来一样，清晰度不降（Retina 屏上保留 2 倍像素）。
5. 贴图可以用鼠标拖动，用滚轮或触控板捏合缩放。
6. 在贴图上点右键，弹出「保存」和「删除」：
   - 保存：按原始像素存成 PNG，放在 `~/Pictures/定影/`。
   - 删除：关掉这张贴图。
7. 可以同时贴多张。
8. 单独安装、单独运行、单独申请屏幕录制权限。

### 不做

- 调整透明度、鼠标点击穿透贴图。
- 复制到剪贴板、标注、画箭头、打码、OCR。
- 快捷键自定义。
- 退出后保留贴图、下次启动恢复。
- 「关闭所有贴图」这类批量操作。
- 截图历史。
- 和声影互相通信或互相避让：两个 app 的框选界面可能同时出现，按 Esc 各自取消。

### 做了也算失败的情况

- 截出来的图比屏幕上看到的糊，或者位置偏了一两个像素。
- 框选时看到的画面和最后截到的不一样。
- 定影自己的框选遮罩被截进去，或者声影录制时的红色虚线框、点击圆圈被截进去。
- 贴图挡住操作以后关不掉。
- 声影有任何改动。

## 3. 约束

- 技术和声影一样：AppKit、ScreenCaptureKit、Carbon 全局热键，macOS 27，Apple Silicon，不引入第三方依赖。XcodeGen 生成工程，`.xcodeproj` 不进 git。
- 不依赖界面的逻辑放进本地 Swift Package `PinframeCore`，并且要有单元测试。
- 发布方式和声影一样：GitHub Releases 发 DMG，匿名签名，不开付费开发者账号。

### 关于快捷键 PrtSc（F13）

- 快捷键是外接 PC 键盘上的 **PrtSc（Print Screen）** 键，一个键就能按。PC 键盘接到 Mac 上时，这个键发出的是 **F13**，定影注册不带修饰键的 F13（`kVK_F13`）。
- 不用 F2：VS Code、Cursor、Zed 都用 F2 做「重命名符号」，而且 Mac 自带键盘上要按 fn+F2。F1～F12 都被 VS Code 默认占用了。两个键的组合（⌘、⌥、⌃ 加字母）不是被应用占了，就是会影响打字或终端里的行编辑。本机装的应用和系统默认都不用 F13。
- Mac 自带键盘上没有 PrtSc，也没有 F13。用笔记本键盘时，从菜单栏图标里点「截图贴图…」。
- 注册失败时（被别的应用占用），发一条通知，提示可以从菜单开始截图。

## 4. 功能细节

### 4.1 截图流程

1. 按 PrtSc 或点菜单项。
   - 没有权限：弹权限说明窗口，流程结束。
   - 框选中再按 PrtSc，等于取消。
2. 用 `SCScreenshotManager` 并行拍下每块屏幕，按屏幕实际像素拍，不带鼠标指针。所有屏幕拍完后再一起显示遮罩，保证每块屏幕都是同一时刻的画面。
   - 拍的时候排除定影自己的窗口，但保留已经贴着的贴图，因为它们是用户正在看的内容。
   - 同时排除声影的所有窗口（按 Bundle ID `io.github.hezizi.echoframe` 找），录制红框和点击圆圈就不会被截进去。
   - 做法：`SCContentFilter(display:excludingApplications:exceptingWindows:)`，排除定影和声影这两个应用，例外放行贴图窗口。
3. 每块屏幕盖一层遮罩，遮罩底下画刚拍下的整屏图，然后压暗，选区里恢复原来的亮度。
   - 左上角的尺寸标签显示截图的实际像素，也就是点数乘以缩放倍数。
   - 按钮是「取消 Esc」和「贴图 ↩」。
   - 最小选区 32×32 点。
4. 按回车或点「贴图」：从这块屏幕的整屏图里按像素裁出选区，遮罩关闭，焦点还给原来的应用，在选区原来的位置出现贴图。贴图只保留选区的像素，不引用整张全屏图。
5. 按 Esc、点「取消」或者再按一次 PrtSc：关闭遮罩，不留任何东西。
6. 拍屏失败（比如屏幕刚好被拔掉）时，通知「定影 · 无法截图」并附上原因。

### 4.2 贴图窗口

- 无边框，带系统阴影。层级在普通窗口之上（`.floating`），切换桌面和全屏应用时都跟着走。
- 初始大小等于选区的点数，图片按原始像素绘制。拖到别的屏幕上，按那块屏幕的缩放倍数显示，大小（点数）不变。
- **拖动**：在图上任意位置按住鼠标拖动。
- **缩放**：用滚轮（每格大约 10%）或触控板捏合，以鼠标所在的点为中心缩放。范围是原始大小的 10%～500%，宽和高都不小于 16 点，长边不超过 6000 点。缩放时在图中央显示百分比，大约 1 秒后淡出。
- **右键菜单**：
  - 「保存」：按原始像素存成 PNG，写入 DPI（72 × 缩放倍数），用「预览」打开时大小和屏幕上一致。文件名 `Pinframe-20261210-153012.png`，重名时加 -2、-3。存好后通知「定影 · 截图已保存」，正文是文件名，点通知在访达里选中这个文件。同一张贴图可以存多次，每次都是新文件，保存后贴图不关。保存失败时通知「定影 · 截图保存失败」并附上原因。
  - 「删除」：关掉这张贴图，不弹确认框。
- 贴图只在内存里，退出定影就没了。

### 4.3 菜单

菜单栏图标点开后：

| 菜单项 | 说明 |
|---|---|
| 截图贴图…  F13 | 和按 PrtSc 一样 |
| 登录时打开 | 勾选项 |
| 打开「图片/定影」文件夹 | 文件夹不存在时先创建 |
| 退出定影 ⌘Q | 直接退出，贴图随之消失 |

### 4.4 通知文案

| 场景 | 标题 | 正文 |
|---|---|---|
| 保存成功 | 定影 · 截图已保存 | 文件名 |
| 保存失败 | 定影 · 截图保存失败 | 失败原因 |
| 拍屏失败 | 定影 · 无法截图 | 失败原因 |
| 快捷键被占用 | 定影 · 快捷键 PrtSc（F13）被占用 | 可以从菜单栏的「截图贴图…」开始截图。 |
| 登录项设置失败 | 定影 · 无法设置登录时打开 | 失败原因 |
| 登录项需要允许 | 定影 · 需要允许登录时打开 | 请在「系统设置 → 通用 → 登录项」里允许定影。 |

### 4.5 权限说明窗口

和声影的说明窗口一样的引导，标题改成「定影需要屏幕录制权限」，正文说明截图需要这项权限。

### 4.6 已知限制

声影录制时用定影截图，定影的框选界面（定格画面和按钮）会被录进视频，因为声影不认识定影的窗口。声影保持不变，这一条不修，写进 README。

## 5. 图标

- **App 图标**：和声影一样的深色渐变圆角底板（`#2B3245` 到 `#161A24`）和白色取景角。取景角中间是一张琥珀色（`#FFB020`）的线框图片，里面有一个太阳和山。
- **菜单栏图标**：同一个图形的单色模板图，跟随菜单栏颜色。定影没有录制状态，只有这一种。
- **设计稿**：18×18，y 向下，取景角的画法照抄声影的 `EchoIcon`。
  - 图片外框：`rect x=5 y=5.7 w=8 h=6.6 rx=1`，描边 1.2。
  - 太阳：圆心 (7.3, 8)，半径 0.85，实心。
  - 山：`M5.6 11.8 L8.4 9.1 L10.1 10.7 L11.1 9.8 L12.4 11.2 V11.8 Z`，实心。
- **DMG 安装窗口背景**：沿用声影的布局。标题改成「把「定影」拖进「应用程序」」，从 app 指向「应用程序」的红点和声波换成琥珀色的虚线箭头。

## 6. 工程结构

```
pinframe/
  project.yml                  → Pinframe.xcodeproj（XcodeGen 生成，不进 git）
  Config/
    Base.xcconfig              Bundle ID、版本号
    Local.xcconfig             团队 ID，不进 git（从声影的复制一份）
    Local.xcconfig.example
  Pinframe/                    App 代码
    AppDelegate.swift
    MenuBar/                   菜单栏图标和菜单
    Selection/                 遮罩窗口、框选视图
    Screenshot/                ScreenshotController、PinWindow
    System/                    HotKey、Notifier、LoginItem、Permissions
    Resources/Assets.xcassets
  Packages/PinframeCore/       本地 Swift Package
    Sources/PinframeCore/      不依赖界面的逻辑
    Sources/IconGenerator/     生成 App 图标
    Sources/DMGBackgroundGenerator/
    Tests/PinframeCoreTests/
  scripts/                     build.sh、test.sh、install.sh、release.sh、dmg-settings.py
  docs/
    superpowers/specs/         设计文档
    superpowers/plans/         实现计划
    reference/echoframe-screenshot-pin.patch
  README.md
```

- `Base.xcconfig`：`PRODUCT_BUNDLE_IDENTIFIER = io.github.hezizi.pinframe`，`PRODUCT_NAME = Pinframe`，`MARKETING_VERSION = 1.0.0`，`CURRENT_PROJECT_VERSION = 1`。
- `project.yml`：`CFBundleDisplayName` 是「定影」，`LSUIElement` 为 true。

### 6.1 代码从哪里来

`docs/reference/echoframe-screenshot-pin.patch` 是声影里截图功能的全部提交（基于声影 `c1ef832`），实现时从这里和声影 `main` 复制代码再改。

| 定影里的位置 | 来源 | 改动 |
|---|---|---|
| `PinframeCore`：`CaptureGeometry`、`SelectionEditing` | 声影 `EchoframeCore` | 原样复制，连同测试 |
| `PinframeCore`：`ScreenshotGeometry`、`PinZoom`、`PNGWriter`、`ImageCrop` | 补丁 | 原样复制，连同测试 |
| `PinframeCore`：`PinframeNaming` | 声影 `RecordingNaming` + 补丁里的 `screenshotURL` | 只留截图的文件名和保存目录 `~/Pictures/定影/` |
| `PinframeCore`：`PinframeMessages` | 补丁里的截图文案 | 「声影」换成「定影」，只留 4.4 那几条 |
| `PinframeCore`：`PinframeIcon` | 声影 `EchoIcon` | 取景角照抄，中间换成图片、太阳和山 |
| `Selection/` | 声影 `main` + 补丁 | 只保留截图要用的样子：定格底图、像素尺寸标签、「贴图 ↩」按钮。录屏专用的部分删掉，不再需要 `SelectionStyle` 这层配置 |
| `System/HotKey` | 补丁 | 只注册 F13 一个快捷键 |
| `System/Notifier`、`LoginItem`、`Permissions` | 声影 `main` | 文案换成定影的 |
| `Screenshot/ScreenshotController`、`PinWindow` | 补丁 | 去掉和录屏互相避让的判断；拍屏时多排除声影的窗口 |
| `IconGenerator`、`DMGBackgroundGenerator` | 声影 | 改成画定影的图形 |
| `scripts/` | 声影 | app 名、显示名、Bundle ID 换成定影的 |

声影里录屏、音频、编码、崩溃恢复相关的代码都不复制。

## 7. README 和发布

- `README.md` 结构和声影的一样：下载安装、第一次使用、截图贴图、菜单、保存位置、已知限制、从源码安装。
- GitHub 上单独建一个仓库，tag 用 `v1.0.0`。
- 最后一个提交单独写版本号 1.0.0。

## 8. 留给实现时决定的

- 贴图阴影和百分比提示的具体样式。
- 滚轮每格的缩放幅度：大致 10%，触控板的精细滚动按比例换算。
- DMG 背景里虚线箭头的具体画法。
