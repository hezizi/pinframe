#!/bin/bash
# 构建 Release 版，装到 /Applications 并打开。
set -euo pipefail
cd "$(dirname "$0")/.."
CONFIG=Release scripts/build.sh
pkill -x Pinframe || true
ditto build/Build/Products/Release/Pinframe.app /Applications/Pinframe.app
open /Applications/Pinframe.app
