#!/usr/bin/env bash
# 修改 config/mi-remote.conf 后：先校验语法 -> 再原子同步到 /etc/keyd/ -> 最后热重载
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONF_SRC="$REPO_DIR/config/mi-remote.conf"
CONF_DST="/etc/keyd/mi-remote.conf"

if ! command -v keyd >/dev/null 2>&1; then
  echo "错误: 未检测到 keyd，请先运行 $REPO_DIR/scripts/install.sh" >&2
  exit 1
fi

echo "==> [1/3] 校验配置语法: $CONF_SRC"
keyd check "$CONF_SRC"

echo "==> [2/3] 同步配置到 $CONF_DST (root:root 0644)"
sudo install -d -m 0755 /etc/keyd
sudo install -m 0644 -o root -g root "$CONF_SRC" "$CONF_DST"

echo "==> [3/3] 热重载 keyd 服务"
sudo keyd reload
echo "✅ 配置已校验、同步并生效。运行 'mi-remote --help' 可随时查看当前映射。"
