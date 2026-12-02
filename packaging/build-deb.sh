#!/usr/bin/env bash
# 构建标准 Ubuntu/Debian 软件包 (.deb)
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PKG_NAME="mi-remote-vibecoding"
VERSION="${VERSION:-1.0.0}"
ARCH="all"
DIST_DIR="$REPO_DIR/dist"
OUT_DEB="$DIST_DIR/${PKG_NAME}_${VERSION}_${ARCH}.deb"

STAGE_DIR="$(mktemp -d)"
trap 'rm -rf "$STAGE_DIR"' EXIT

PKG_ROOT="$STAGE_DIR/${PKG_NAME}_${VERSION}_${ARCH}"
mkdir -p \
  "$PKG_ROOT/DEBIAN" \
  "$PKG_ROOT/etc/keyd" \
  "$PKG_ROOT/usr/bin" \
  "$PKG_ROOT/usr/libexec/mi-remote" \
  "$PKG_ROOT/usr/share/doc/$PKG_NAME"

# 安装包内文件与规范权限
install -m 0644 "$REPO_DIR/config/mi-remote.conf" "$PKG_ROOT/etc/keyd/mi-remote.conf"
install -m 0755 "$REPO_DIR/scripts/mi-remote" "$PKG_ROOT/usr/bin/mi-remote"
install -m 0755 "$REPO_DIR/scripts/focus-antigravity.sh" "$PKG_ROOT/usr/libexec/mi-remote/focus-antigravity.sh"
install -m 0644 "$REPO_DIR/README.md" "$PKG_ROOT/usr/share/doc/$PKG_NAME/README.md"
install -m 0644 "$REPO_DIR/LICENSE" "$PKG_ROOT/usr/share/doc/$PKG_NAME/copyright"

# 声明 conffiles（升级时保留用户对 /etc/keyd/mi-remote.conf 的自定义修改）
cat > "$PKG_ROOT/DEBIAN/conffiles" <<'EOF'
/etc/keyd/mi-remote.conf
EOF

# Debian control 元信息
cat > "$PKG_ROOT/DEBIAN/control" <<EOF
Package: ${PKG_NAME}
Version: ${VERSION}
Section: utils
Priority: optional
Architecture: ${ARCH}
Maintainer: Logmos <septlogmos@gmail.com>
Depends: python3, xdotool
Recommends: bluez
Homepage: https://github.com/Logmos/mi-remote-vibecoding
Description: Xiaomi Bluetooth Remote 2 Pro controller for Ubuntu VibeCoding
 Maps the Xiaomi Bluetooth Voice Remote 2 Pro (VID:PID 2717:32b8) to
 Antigravity VibeCoding shortcuts via keyd (evdev layer), including tap/hold
 actions, a TV Fn-layer, window focus shortcut, and the mi-remote CLI tool.
EOF

# postinst：如已安装 keyd 则自动重载，并给出用户态后续引导
cat > "$PKG_ROOT/DEBIAN/postinst" <<'EOF'
#!/bin/sh
set -e

if [ "$1" = "configure" ]; then
  if command -v keyd >/dev/null 2>&1; then
    if systemctl is-active --quiet keyd 2>/dev/null; then
      keyd reload || true
    fi
  else
    echo ""
    echo "[mi-remote-vibecoding] 未检测到 keyd，请以普通用户运行以下命令一键安装："
    echo "  mi-remote install-keyd"
  fi
  echo ""
  echo "[mi-remote-vibecoding] 安装完成！请以普通桌面用户运行以下命令启用主页键聚焦 Antigravity："
  echo "  mi-remote setup-shortcut"
  echo "查看当前按键映射与状态："
  echo "  mi-remote --help"
  echo "  mi-remote status"
fi
EOF
chmod 0755 "$PKG_ROOT/DEBIAN/postinst"

# postrm：卸载/清理后自动重载 keyd
cat > "$PKG_ROOT/DEBIAN/postrm" <<'EOF'
#!/bin/sh
set -e

if [ "$1" = "remove" ] || [ "$1" = "purge" ]; then
  if command -v keyd >/dev/null 2>&1 && systemctl is-active --quiet keyd 2>/dev/null; then
    keyd reload || true
  fi
fi
EOF
chmod 0755 "$PKG_ROOT/DEBIAN/postrm"

mkdir -p "$DIST_DIR"
find "$PKG_ROOT" -type d -exec chmod 0755 {} +
dpkg-deb --root-owner-group --build "$PKG_ROOT" "$OUT_DEB"
echo "✅ 已构建标准 .deb 软件包: $OUT_DEB"
