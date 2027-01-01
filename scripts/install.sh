#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

if printf '%s' "$ROOT" | LC_ALL=C grep -q '[^ -~]'; then
  echo "ERROR: 工程路径包含非 ASCII 字符（中文等）：$ROOT" >&2
  echo "请将工程复制到纯英文路径（如 ~/linklab-smart-dorm）后再运行。" >&2
  exit 1
fi

DEVECO_HOME="${DEVECO_HOME:-/Applications/DevEco-Studio.app/Contents}"
if [[ -z "${HDC:-}" ]]; then
  if [[ -x "$DEVECO_HOME/sdk/default/openharmony/toolchains/hdc" ]]; then
    HDC="$DEVECO_HOME/sdk/default/openharmony/toolchains/hdc"
  elif command -v hdc >/dev/null 2>&1; then
    HDC="$(command -v hdc)"
  else
    echo "ERROR: 未找到 hdc，请先启动模拟器并安装 HarmonyOS SDK。" >&2
    exit 1
  fi
fi

HAP="$ROOT/entry/build/default/outputs/default/entry-default-unsigned.hap"
if [[ ! -f "$HAP" ]]; then
  echo "ERROR: 未找到 HAP，请先执行 bash scripts/build.sh。" >&2
  exit 1
fi

if ! "$HDC" list targets 2>/dev/null | grep -q '127.0.0.1'; then
  echo "ERROR: 未检测到模拟器/设备，请先在 DevEco Studio 的 Device Manager 中启动模拟器。" >&2
  "$HDC" list targets 2>&1 || true
  exit 1
fi

"$HDC" install -r "$HAP"
"$HDC" shell aa force-stop com.example.linklab >/dev/null 2>&1 || true
"$HDC" shell aa start -a EntryAbility -b com.example.linklab
echo "已安装并启动：com.example.linklab / EntryAbility"
