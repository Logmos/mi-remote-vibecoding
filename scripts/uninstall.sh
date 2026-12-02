#!/usr/bin/env bash
# 一键卸载/回滚小米蓝牙遥控器映射配置
# 请以普通桌面用户身份运行（不要用 sudo ./scripts/uninstall.sh）。
set -euo pipefail

if [[ "$EUID" -eq 0 ]]; then
  echo "错误: 请勿使用 sudo 直接运行本脚本，否则无法清理当前用户的 GNOME 快捷键。" >&2
  echo "正确用法: $0" >&2
  exit 1
fi

echo "==> [1/3] 移除 /etc/keyd/mi-remote.conf 并重载 keyd"
sudo rm -f /etc/keyd/mi-remote.conf
if systemctl is-active --quiet keyd 2>/dev/null; then
  sudo keyd reload || true
fi

echo "==> [2/3] 移除命令行工具 ~/.local/bin/mi-remote"
rm -f "$HOME/.local/bin/mi-remote"

echo "==> [3/3] 清理 GNOME F14 自定义快捷键"
if command -v gsettings >/dev/null 2>&1; then
  SCHEMA="org.gnome.settings-daemon.plugins.media-keys"
  ITEM_PATH="/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/mi-remote-focus-antigravity/"
  ITEM_SCHEMA="org.gnome.settings-daemon.plugins.media-keys.custom-keybinding:${ITEM_PATH}"

  CURRENT="$(gsettings get "$SCHEMA" custom-keybindings)"
  NEW_LIST="$(python3 - "$CURRENT" "$ITEM_PATH" <<'PY'
import ast, sys
raw = sys.argv[1].strip()
item = sys.argv[2]
if raw.startswith("@as "):
    raw = raw[4:]
items = [x for x in (ast.literal_eval(raw) if raw else []) if x != item]
print("@as []" if not items else repr(items))
PY
)"
  gsettings set "$SCHEMA" custom-keybindings "$NEW_LIST"
  gsettings reset-recursively "$ITEM_SCHEMA" 2>/dev/null || true
  echo "    已清理 GNOME F14 快捷键"
fi

echo "✅ 回滚完成（如需彻底停止 keyd 服务，请运行：sudo systemctl disable --now keyd）。"
