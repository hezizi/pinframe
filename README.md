<p align="center">
  <img src="Pinframe/Resources/Assets.xcassets/AppIcon.appiconset/icon_128x128@2x.png" width="128" height="128" alt="定影图标">
</p>

# 定影 Pinframe

macOS 菜单栏截图贴图小工具。按 ⌥⌘Z，拖一个框，回车，截下来的图会贴在屏幕上，可以拖动、缩放，右键复制、保存或删除。

按下 ⌥⌘Z 的那一刻画面先定格，再在定格的画面上框选，所以弹出菜单、悬停提示、正在播放的视频画面都能截到。

## 系统要求

- Apple Silicon 的 Mac，macOS 27 及以上

## 下载安装

1. 在 [Releases](https://github.com/hezizi/pinframe/releases) 下载最新的 `Pinframe-版本号.dmg`，双击打开。
2. 把「定影」拖进「应用程序」文件夹。
3. 第一次打开会提示无法验证开发者，因为定影没有经过苹果公证。点「完成」，然后打开 系统设置 → 隐私与安全性，拉到最下面点「仍要打开」，输入密码确认。

   也可以在终端里运行这行，然后正常双击打开：

   ```bash
   xattr -dr com.apple.quarantine /Applications/Pinframe.app
   ```

更新时下载新的 DMG，同样拖进「应用程序」替换旧版，第一次打开同样要点「仍要打开」。定影不会自动检查更新。

1.0.2 及更早的版本用的是匿名签名，每个版本的签名都不同；之后的版本改用固定的开发者证书签名。所以**从 1.0.2 及更早的版本更新时，屏幕录制权限需要重新打开一次**，以后再更新就不用了：系统设置里「定影」的开关可能还显示为打开，但已经失效。把它关掉再打开，然后退出并重新打开定影。如果还是一直提示要权限，在终端里清掉旧的授权，再按 ⌥⌘Z 重新授权：

```bash
tccutil reset ScreenCapture io.github.hezizi.pinframe
```

## 从源码安装

需要完整的 Xcode（App Store 免费下载）和 Homebrew。

1. 打开 Xcode → Settings → Accounts，登录 Apple ID，出现 "Personal Team" 即可。
2. 查出个人团队的 10 位 ID：

   ```bash
   security find-identity -v -p codesigning
   ```

   输出形如 `Apple Development: … (XXXXXXXXXX)`。如果列表是空的，第一次构建时 Xcode 会自动创建证书，之后再查。

3. 把团队 ID 写进本地配置（这个文件不进 git）：

   ```bash
   cp Config/Local.xcconfig.example Config/Local.xcconfig
   ```

   然后把 `Config/Local.xcconfig` 里的 `XXXXXXXXXX` 换成你的团队 ID。

4. 安装 XcodeGen：

   ```bash
   brew install xcodegen
   ```

5. 构建并安装到「应用程序」，装好后会自动打开：

   ```bash
   scripts/install.sh
   ```

之后改了代码，再跑一次 `scripts/install.sh` 就是更新。用固定的个人团队签名，屏幕录制权限在重新编译后不会丢。

## 第一次使用

1. 菜单栏会出现一个取景框图标，中间是一张小图片。Dock 里没有定影。
2. 按 ⌥⌘Z（或点菜单栏图标 →「截图贴图…」），系统会弹出屏幕录制权限提示。
3. 到「系统设置 → 隐私与安全性 → 屏幕录制」里打开「定影」。如果系统提示，退出定影再重新打开。
4. 再按 ⌥⌘Z，画面定格、变暗，就可以框选了。

以后如果权限被关掉，按 ⌥⌘Z 会弹出定影的说明窗口，点「打开系统设置」直接跳到对应页面。

## 截图贴图

1. 按 **⌥⌘Z**，或者点菜单栏图标 →「截图贴图…」。
2. 定影先拍下所有屏幕，画面定格、变暗。弹出菜单、鼠标悬停提示也会一起定格，可以截到。
3. 拖一个框：拖四个角调整大小（最小 32×32），在框里拖动整体移动，在框外拖会重新框一个，**点一下不拖**选中整块屏幕。左上角显示截图的像素尺寸。
4. 按 **回车** 或点「贴图」，选区变成一张贴图，留在原来的位置。按 **Esc**、点「取消」或再按一次 ⌥⌘Z 取消。

贴图浮在普通窗口之上，切换桌面、进全屏应用也跟着走，可以同时贴好几张：

- **拖动**：在图上按住拖。
- **缩放**：滚轮或触控板双指捏合，以鼠标位置为中心，范围是原始大小的 10%～500%。缩放时中间会短暂显示百分比。
- **右键 → 复制**：按原始像素放进剪贴板，在聊天软件、文档、图片编辑器里直接粘贴就是原图。
- **右键 → 保存**：按原始像素存成 PNG，放在「图片/定影」，文件名形如 `Pinframe-20261210-153012.png`，同一秒存多张时加 -2、-3。存好后弹出通知，点通知在访达里选中文件。贴图保存后不会关掉，可以再存。用「预览」打开时，大小和屏幕上一致。
- **右键 → 删除**：关掉这张贴图。

新的截图会把已经贴着的贴图一起截进去。

## 菜单

| 菜单项 | 作用 |
|---|---|
| 截图贴图… ⌥⌘Z | 同快捷键 |
| 登录时打开 | 开机登录后自动启动定影 |
| 打开「图片/定影」文件夹 | 在访达里打开保存位置，没有时先创建 |
| 退出定影 ⌘Q | 退出，贴图随之消失 |

## 保存位置

截图保存在 `~/Pictures/定影/`，访达里显示为「图片/定影」。

## 已知限制

- ⌥⌘Z 不能自定义。如果被其他应用占用，定影启动时会发通知，这时可以从菜单栏截图。定影运行时，其他应用里的 ⌥⌘Z 会被它占用。
- 贴图只在屏幕上，退出定影后就没了，需要留下的先右键保存。
- 和声影一起用：截图不会截到声影录制时的红色虚线和点击圆圈；但声影录制时用定影截图，定影的框选界面（定格画面和按钮）会被录进视频。
- Netflix 这类有版权保护的视频，截出来那块是黑的，这是系统的限制。

## 开发

```bash
scripts/test.sh      # 单元测试（Swift 包 PinframeCore）
scripts/build.sh     # 生成 Xcode 项目并构建 Debug 版；CONFIG=Release 构建发布版
scripts/install.sh   # 构建 Release 版，装到 /Applications 并打开
scripts/release.sh   # 构建 Release 版，打包成 dist/Pinframe-版本号.dmg
```

App 图标和 DMG 窗口背景图都由程序生成，改了图案后重新生成：

```bash
cd Packages/PinframeCore && swift run IconGenerator ../../Pinframe/Resources/Assets.xcassets/AppIcon.appiconset
cd Packages/PinframeCore && swift run DMGBackgroundGenerator ../../scripts/dmg
```

DMG 打开后的窗口布局由 [dmgbuild](https://github.com/dmgbuild/dmgbuild) 写入，配置在 `scripts/dmg-settings.py`，背景里的图标位置要和它的 `icon_locations` 保持一致。`scripts/release.sh` 第一次运行时会联网把 dmgbuild 装进 `build/dmgbuild-venv`。

发新版：

1. 改 `Config/Base.xcconfig` 里的 `MARKETING_VERSION`，`CURRENT_PROJECT_VERSION` 加 1，提交。
2. 运行 `scripts/release.sh`。
3. 打 tag（如 `v1.0.0`）并推送，在 GitHub 上新建 Release，选这个 tag，把 DMG 拖进附件。

`Pinframe.xcodeproj` 由 XcodeGen 根据 `project.yml` 生成，不进 git。想用 Xcode 调试时，先跑一次 `scripts/build.sh` 或 `xcodegen generate`，再打开它。

目录结构：

```
Packages/PinframeCore/    不依赖界面的逻辑，全部有单元测试
  Geometry/               选区坐标换算、拖框和调角
  Screenshot/             截图裁剪换算、贴图缩放、PNG 编码保存、拍屏排除规则
  Output/                 文件命名、通知文案
  Permission/             没有屏幕录制权限时的提示步骤
  Icon/                   图标图形（菜单栏和 App 图标共用）
Pinframe/                 AppKit 应用
  MenuBar/                菜单栏图标和菜单
  Selection/              框选遮罩
  Screenshot/             截图流程、贴图窗口
  System/                 快捷键、权限、通知、登录项
docs/superpowers/         设计文档、实现计划、验收记录
docs/reference/           声影里截图功能的原始提交（补丁）
```

调试时可以看定影的日志：

```bash
/usr/bin/log stream --level info --predicate 'subsystem == "io.github.hezizi.pinframe"'
```
