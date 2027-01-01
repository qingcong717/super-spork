#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

if printf '%s' "$ROOT" | LC_ALL=C grep -q '[^ -~]'; then
  echo "ERROR: 工程路径包含非 ASCII 字符（中文等）：$ROOT" >&2
  echo "请将工程复制到纯英文路径（如 ~/linklab-smart-dorm）后再构建。" >&2
  exit 1
fi

DEVECO_HOME="${DEVECO_HOME:-/Applications/DevEco-Studio.app/Contents}"
if [[ -x "$DEVECO_HOME/tools/hvigor/bin/hvigorw" ]]; then
  export NODE_HOME="$DEVECO_HOME/tools/node"
  export JAVA_HOME="$DEVECO_HOME/jbr/Contents/Home"
  export DEVECO_SDK_HOME="$DEVECO_HOME/sdk"
  export PATH="$NODE_HOME/bin:$JAVA_HOME/bin:$PATH"
  HVIGOR="$DEVECO_HOME/tools/hvigor/bin/hvigorw"
elif command -v hvigorw >/dev/null 2>&1; then
  HVIGOR="$(command -v hvigorw)"
else
  echo "ERROR: 未找到 hvigorw，请安装 DevEco Studio 或将其 tools/hvigor/bin 加入 PATH。" >&2
  exit 1
fi

"$HVIGOR" --mode module -p product=default -p module=entry@default \
  -p buildMode=debug assembleHap --no-daemon

echo ""
echo "HAP: $ROOT/entry/build/default/outputs/default/entry-default-unsigned.hap"
echo "如需安装到已启动的模拟器：bash scripts/install.sh"
