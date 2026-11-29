{
  bash,
  curl,
  writeShellScriptBin,
}:
writeShellScriptBin "cursor-id-modifier" ''
  set -euo pipefail

  if [ "''${EUID:-$(id -u)}" -ne 0 ]; then
    echo "[ERROR] 请使用 sudo 运行此脚本 (安装和修改系统文件需要权限)"
    echo "示例: sudo cursor-id-modifier"
    exit 1
  fi

  rm -f "/tmp/cursor_linux_id_modifier.log"

  SCRIPT_URL="https://raw.githubusercontent.com/yuaotian/go-cursor-help/refs/heads/master/scripts/run/cursor_linux_id_modifier.sh"
  TEMP_SCRIPT=$(mktemp)

  ${curl}/bin/curl -fsSL "$SCRIPT_URL" -o "$TEMP_SCRIPT"
  chmod +x "$TEMP_SCRIPT"

  sed -i 's/pgrep -f "cursor"/pgrep -f "\/cursor"/' "$TEMP_SCRIPT"
  sed -i 's/pkill -f "cursor"/pkill -f "\/cursor"/' "$TEMP_SCRIPT"

  ${bash}/bin/bash "$TEMP_SCRIPT"
  rm -f "$TEMP_SCRIPT"
''
