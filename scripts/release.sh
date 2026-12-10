#!/bin/bash
# 构建 Release 版并打包成 dist/Pinframe-<版本>.dmg，用来上传到 GitHub Releases。
# 版本号取自 Config/Base.xcconfig 的 MARKETING_VERSION。
# 用个人团队的 Apple Development 证书签名，没有 Developer ID 和公证：
# 别人下载后第一次打开会被系统拦下，打开方法见 DMG 里的说明和 README。
# 签名里能看到证书上的邮箱和姓名。证书不变，系统就认得是同一个应用，更新后屏幕录制权限不用重新打开。
set -euo pipefail
cd "$(dirname "$0")/.."

version=$(sed -n 's/^MARKETING_VERSION *= *//p' Config/Base.xcconfig)
if [ -z "$version" ]; then
  echo "Config/Base.xcconfig 里没有 MARKETING_VERSION" >&2
  exit 1
fi

CONFIG=Release scripts/build.sh
app=build/Build/Products/Release/Pinframe.app

built=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$app/Contents/Info.plist")
if [ "$built" != "$version" ]; then
  echo "构建出的版本是 $built，和 MARKETING_VERSION $version 不一致" >&2
  exit 1
fi
codesign --verify --deep --strict "$app"

staging=$(mktemp -d)
trap 'rm -rf "$staging"' EXIT
ditto "$app" "$staging/Pinframe.app"

# 去掉调试符号（里面有构建机上的源码路径），strip 会让签名失效，再用构建时的同一张证书重新签名。
# 钥匙串里可能有几张同名证书，按构建签名的叶证书 SHA-1 指定是哪一张。
exe="$staging/Pinframe.app/Contents/MacOS/Pinframe"
certs=$(mktemp -d "$staging/certs.XXXX")
app_abs="$PWD/$app"
(cd "$certs" && codesign -d --extract-certificates "$app_abs" 2>/dev/null)
identity=$(shasum -a 1 "$certs/codesign0" | cut -d' ' -f1 | tr a-f A-F)
rm -rf "$certs"
strip -S -x "$exe"
codesign --force --sign "$identity" --preserve-metadata=identifier,entitlements,requirements,flags,runtime \
  "$staging/Pinframe.app"
codesign --verify --strict "$staging/Pinframe.app"
# 先存下输出再检查：pipefail 下 grep -q 提前退出会让 codesign 收到 SIGPIPE，整条管道算失败。
signature=$(codesign -dvv "$staging/Pinframe.app" 2>&1)
if ! grep -q '^Authority=Apple Development:' <<<"$signature"; then
  echo "签名不是 Apple Development 证书" >&2
  exit 1
fi
# 识别条件绑在证书上而不是这次构建的内容指纹上，更新后屏幕录制权限才能保留。
requirement=$(codesign -d -r- "$staging/Pinframe.app" 2>&1)
if grep -q 'cdhash' <<<"$requirement"; then
  echo "识别条件还是内容指纹" >&2
  exit 1
fi
if grep -aqF "$HOME" "$exe"; then
  echo "程序里还有本机路径 $HOME" >&2
  exit 1
fi

cat > "$staging/打不开时看这里.txt" <<'EOF'
定影没有经过苹果公证，第一次打开会提示无法验证开发者。

1. 把「定影」拖进「应用程序」文件夹。
2. 双击打开，看到提示后点「完成」。
3. 打开 系统设置 → 隐私与安全性，拉到最下面，点「仍要打开」，再输入密码确认。

也可以在终端里运行下面这行，然后正常双击打开：

xattr -dr com.apple.quarantine /Applications/Pinframe.app

从 1.0.2 及更早的版本更新时，屏幕录制权限需要重新打开一次，以后再更新就不用了：
在 系统设置 → 隐私与安全性 → 屏幕录制 里，把「定影」先关掉再打开，然后退出并重新打开定影。
如果还是一直提示要权限，在终端里运行下面这行，再按 ⌥⌘Z 重新授权：

tccutil reset ScreenCapture io.github.hezizi.pinframe
EOF

# 用 dmgbuild 写 Finder 窗口布局和背景图，第一次运行时装进 build/dmgbuild-venv。
dmgbuild=build/dmgbuild-venv/bin/dmgbuild
if [ ! -x "$dmgbuild" ]; then
  python3 -m venv build/dmgbuild-venv
  build/dmgbuild-venv/bin/pip install --quiet --disable-pip-version-check dmgbuild==2.0.0
fi

mkdir -p dist
dmg="dist/Pinframe-$version.dmg"
rm -f "$dmg"
"$dmgbuild" -s scripts/dmg-settings.py \
  -D app="$staging/Pinframe.app" \
  -D readme="$staging/打不开时看这里.txt" \
  -D background=scripts/dmg/background.png \
  "定影 $version" "$dmg" >/dev/null

echo "已生成 $dmg"
shasum -a 256 "$dmg"
