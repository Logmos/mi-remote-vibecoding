#!/usr/bin/env bash
# 一键安装并启用小米蓝牙遥控器 2 Pro -> Antigravity VibeCoding 映射
# 请以普通桌面用户身份运行（不要用 sudo ./scripts/install.sh），脚本仅在需要 root 的步骤调用 sudo。
set -euo pipefail

if [[ "$EUID" -eq 0 ]]; then
  echo "错误: 请勿使用 sudo 直接运行本脚本，否则 GNOME 快捷键会写入 root 用户。" >&2
  echo "正确用法: $0" >&2
  exit 1
fi

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONF_SRC="$REPO_DIR/config/mi-remote.conf"
CONF_DST="/etc/keyd/mi-remote.conf"
FOCUS_SCRIPT="$REPO_DIR/scripts/focus-antigravity.sh"
CLI_SCRIPT="$REPO_DIR/scripts/mi-remote"
LOCAL_BIN="$HOME/.local/bin"
KEYD_REF="${KEYD_REF:-v2.6.0}"

# 0. 检查基础依赖
for dep in python3 xdotool; do
  if ! command -v "$dep" >/dev/null 2>&1; then
    echo "错误: 缺少依赖 '$dep'，请先安装: sudo apt-get install -y $dep" >&2
    exit 1
  fi
done

# 1. 安装 keyd（使用安全临时目录 + 自动清理 + 固定稳定版本）
echo "==> [1/5] 检查/安装 keyd ($KEYD_REF)"
if ! command -v keyd >/dev/null 2>&1; then
  MISSING_BUILD_DEPS=()
  for tool in git gcc make; do
    command -v "$tool" >/dev/null 2>&1 || MISSING_BUILD_DEPS+=("$tool")
  done
  if (( ${#MISSING_BUILD_DEPS[@]} > 0 )); then
    echo "    缺少编译依赖: ${MISSING_BUILD_DEPS[*]}，尝试通过 apt 安装..."
    sudo apt-get update
    sudo apt-get install -y build-essential git
  else
    echo "    编译工具 (git/gcc/make) 已就绪，跳过 apt-get。"
  fi
  TMP_DIR="$(mktemp -d)"
  trap 'rm -rf "$TMP_DIR"' EXIT
  git clone --depth 1 --branch "$KEYD_REF" https://github.com/rvaiya/keyd "$TMP_DIR/keyd"
  make -C "$TMP_DIR/keyd"
  sudo make -C "$TMP_DIR/keyd" install
else
  echo "    keyd 已安装: $(command -v keyd)"
fi

# 2. 先校验再同步配置文件（不软链到 /home，符合 FHS 与最小权限原则）
echo "==> [2/5] 校验并同步配置到 $CONF_DST"
keyd check "$CONF_SRC"
sudo install -d -m 0755 /etc/keyd
sudo install -m 0644 -o root -g root "$CONF_SRC" "$CONF_DST"

# 3. 启动并重载 keyd 服务
echo "==> [3/5] 启动并重载 keyd 服务"
sudo systemctl enable --now keyd
sudo keyd reload

# 4. 安装用户态 CLI 工具 mi-remote 到 ~/.local/bin
echo "==> [4/5] 安装命令行工具 mi-remote 到 $LOCAL_BIN/mi-remote"
chmod +x "$FOCUS_SCRIPT" "$CLI_SCRIPT"
mkdir -p "$LOCAL_BIN"
ln -sf "$CLI_SCRIPT" "$LOCAL_BIN/mi-remote"

# 5. 安全注册 GNOME 快捷键 F14 -> 聚焦 Antigravity 窗口
echo "==> [5/5] 注册 GNOME 快捷键 F14 -> 聚焦 Antigravity 窗口"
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
items = ast.literal_eval(raw) if raw else []
if item not in items:
    items.append(item)
print(repr(items))
PY
)"
  gsettings set "$SCHEMA" custom-keybindings "$NEW_LIST"
  gsettings set "$ITEM_SCHEMA" name "Mi Remote: Focus Antigravity"
  gsettings set "$ITEM_SCHEMA" command "$FOCUS_SCRIPT"
  gsettings set "$ITEM_SCHEMA" binding "F14"
  echo "    已绑定 F14 -> $FOCUS_SCRIPT"
else
  echo "    未检测到 gsettings，请在桌面设置中手动将 F14 绑定到: $FOCUS_SCRIPT"
fi

echo ""
echo "✅ 安装完成！常用命令："
echo "   mi-remote --help    查看当前生效映射表"
echo "   mi-remote status    查看服务与遥控器状态"
echo "   mi-remote edit      编辑映射配置"
echo "   mi-remote reload    校验并热重载配置"
