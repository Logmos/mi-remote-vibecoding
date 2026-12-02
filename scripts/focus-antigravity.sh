#!/usr/bin/env bash
# 一键聚焦 Antigravity 桌面客户端窗口（由 GNOME 快捷键 F14 触发）
set -euo pipefail

command -v xdotool >/dev/null 2>&1 || exit 0

wid="$(xdotool search --onlyvisible --class "antigravity" 2>/dev/null | head -n 1 || true)"
if [[ -n "$wid" ]]; then
  xdotool windowactivate "$wid"
fi
