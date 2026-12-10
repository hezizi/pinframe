#!/bin/bash
# 跑 PinframeCore 的单元测试。额外参数原样传给 swift test（如 --filter）。
set -euo pipefail
cd "$(dirname "$0")/.."
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
swift test --package-path Packages/PinframeCore "$@"
