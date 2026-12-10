# dmgbuild 的配置：DMG 打开后的 Finder 窗口布局。由 scripts/release.sh 调用。
# 图标坐标是图标中心，单位点，原点在窗口左上角，要和
# Packages/PinframeCore/Sources/DMGBackgroundGenerator/main.swift 里的 Layout 一致。
import os.path

app = defines["app"]  # noqa: F821
readme = defines["readme"]  # noqa: F821
background = defines["background"]  # noqa: F821，旁边的 @2x 图会自动合成进去

app_name = os.path.basename(app)
readme_name = os.path.basename(readme)

format = "UDZO"
filesystem = "APFS"

files = [app, readme]
symlinks = {"Applications": "/Applications"}

# 位置是屏幕左下角为原点。高度含标题栏，可视区约 640×500；背景图画到 1200×900，拉大窗口也不露白底。
# 所有图标连同名字都要落在可视区里，否则 Finder 会出现滚动条。
window_rect = ((200, 300), (640, 528))
default_view = "icon-view"
show_status_bar = False
show_tab_view = False
show_toolbar = False
show_pathbar = False
show_sidebar = False

icon_size = 120
text_size = 13
arrange_by = None
label_pos = "bottom"
show_icon_preview = False
icon_locations = {
    app_name: (170, 200),
    "Applications": (470, 200),
    readme_name: (515, 360),
}
