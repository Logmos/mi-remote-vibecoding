# mi-remote-vibecoding

将 **小米蓝牙语音遥控器 2 Pro**（VID:PID `2717:32b8`）改造为 Ubuntu 下操控 **Antigravity** 的无线 VibeCoding 控制器。

> 架构：`keyd`（内核 evdev 层，仅隔离匹配 `2717:32b8`，不影响主键盘与无线鼠标） + GNOME 自定义快捷键触发用户态窗口聚焦脚本 + `mi-remote` CLI 管理工具。

---

## 1. 快速安装（其他 Ubuntu 主机）

### 方式 A：通过标准 `.deb` 软件包安装（推荐）

从 [GitHub Releases](https://github.com/Logmos/mi-remote-vibecoding/releases) 下载最新 `mi-remote-vibecoding_<version>_all.deb`：

```bash
# 1. 安装 .deb 包（自动部署 /etc/keyd/mi-remote.conf 与 /usr/bin/mi-remote）
sudo apt install ./mi-remote-vibecoding_1.0.0_all.deb

# 2. 若目标主机尚未安装 keyd，一键编译安装并启动（默认 v2.6.0）
mi-remote install-keyd

# 3. 为当前桌面用户注册 GNOME F14 聚焦快捷键（请勿加 sudo）
mi-remote setup-shortcut

# 4. 查看当前生效映射与状态
mi-remote --help
mi-remote status
```

卸载：
```bash
mi-remote setup-shortcut --remove
sudo apt purge mi-remote-vibecoding
```

### 方式 B：从源码安装

```bash
git clone https://github.com/Logmos/mi-remote-vibecoding.git
cd mi-remote-vibecoding
make install   # 请以普通用户运行，脚本仅在需要 root 的步骤请求 sudo
```

---

## 2. 当前默认按键映射（配置文件：`config/mi-remote.conf`）

### 主层（单手盲操）

| 物理键 | 实测 keycode (`keyd`) | 短按 | 长按（350~400ms） | 用途 |
|---|---|---|---|---|
| **语音键** | `KEY_F5` (`f5`) | `Ctrl+M` | `F5` | 短按开关 Antigravity 原生语音输入；长按兼容 CLI 语音/刷新 |
| **OK / 确认** | `KEY_ENTER` (`enter`) | `Enter` | `Alt+Enter` | 短按发送/确认；长按 Accept 批准变更 |
| **返回** | `KEY_BACK` (`back`) | `Esc` | `Alt+Shift+Enter` | 短按取消语音/中断；长按 Reject 拒绝变更 |
| **上 / 下** | `KEY_UP` / `DOWN` | `PageUp` / `PageDown` | — | 沙发距离大步翻页滚动对话 |
| **左 / 右** | `KEY_LEFT` / `RIGHT` | `Alt+Shift+Tab` / `Alt+Tab` | — | 切换桌面窗口（Antigravity ↔ 浏览器/终端） |
| **主页** | `KEY_HOME` (`home`) | `F14` → 聚焦脚本 | — | 一键拉起并聚焦 Antigravity 窗口 |
| **菜单** | `KEY_COMPOSE` (`compose`) | `Ctrl+N` | `Shift+Tab` | 短按新建对话；长按切换焦点/模式 |
| **音量 ±** | `KEY_VOLUMEUP` / `DOWN` | 系统音量 + / - | — | 保留系统音量调节 |
| **TV 独立键** | `KEY_GRAVE` (`grave`) | `Tab` | 按住进入 **TV 组合层** | 短按接受补全/切焦点；按住充当 `Fn` 修饰键 |
| **电源键** | *(触发休眠断连)* | — | — | **请勿使用**（按下会导致蓝牙休眠断连） |

### TV 组合层（按住 TV 键不放 + 按其他键）

| 组合 | 映射动作 | 用途 |
|---|---|---|
| `TV + 上 / 下` | `Up` / `Down` | 精细逐行移动 / 选择菜单项 / 终端历史命令 |
| `TV + 左 / 右` | `Ctrl+Shift+Tab` / `Ctrl+Tab` | 应用内切换标签页 |
| `TV + OK` | 宏：`yes` + `Enter` | 一键审批回复 `yes` |
| `TV + 返回` | `Ctrl+C` | 终端强制中断 |
| `TV + 菜单` | `Backspace` | 退格删除 |
| `TV + 音量 ±` | `Ctrl+=` / `Ctrl+-` | 放大 / 缩小客户端字号 |
| `TV + 语音键` | `F13` | 预留给离线本地 Whisper 语音开关 |

---

## 3. 命令行工具 `mi-remote`

| 命令 | 说明 |
|---|---|
| `mi-remote --help` / `mi-remote show` | 实时解析生效配置并打印完整按键映射表（配置不同步时自动提醒） |
| `mi-remote status` | 检查 `keyd` 服务、配置同步状态、遥控器 (`2717:32b8`) 在线状态与 `F14` 快捷键 |
| `mi-remote edit` | 打开映射配置文件进行编辑 |
| `mi-remote reload` | 先用 `keyd check` 校验语法，通过后原子同步到 `/etc/keyd/mi-remote.conf` 并热重载 |
| `mi-remote setup-shortcut [--remove]` | 为当前桌面用户注册 / 移除 GNOME `F14` 聚焦快捷键 |
| `mi-remote install-keyd [--ref v2.6.0]` | 在全新 Ubuntu 主机上一键编译安装并启动 `keyd` |

---

## 4. 蓝牙配对提示（全新主机）

1. 长按遥控器配对组合键（常见为 **返回 + 主页** 约 5 秒）进入配对广播；
2. 在 Ubuntu 蓝牙设置中连接「小米蓝牙语音遥控器」，或终端执行：
   ```bash
   bluetoothctl pair <REMOTE_MAC>
   bluetoothctl trust <REMOTE_MAC>
   bluetoothctl connect <REMOTE_MAC>
   ```
3. 运行 `mi-remote status` 确认 `遥控器 (2717:32b8): 已连接`。

---

## 5. 本地构建 `.deb` 包与开发

```bash
make test           # 校验全部脚本语法与 CLI
make deb            # 构建 dist/mi-remote-vibecoding_1.0.0_all.deb
make clean          # 清理构建产物
```

项目结构：
```text
.
├── config/
│   └── mi-remote.conf                 # 生效映射配置源（带详细注释，打包声明为 conffiles）
├── scripts/
│   ├── mi-remote                      # CLI 管理工具（支持源码模式与 .deb 系统安装模式）
│   ├── focus-antigravity.sh           # 一键聚焦 Antigravity 窗口脚本
│   ├── install.sh                     # 源码一键安装脚本
│   ├── reload.sh                      # 校验 -> 原子同步 -> 热重载
│   └── uninstall.sh                   # 一键回滚卸载
├── packaging/
│   └── build-deb.sh                   # 标准 Debian .deb 打包脚本
├── .github/workflows/release.yml      # CI 校验与 Tag 自动构建发布 .deb
├── Makefile
├── LICENSE
└── README.md
```

---

## 6. 灵感与致谢

本方案借鉴了社区同类项目的设计理念：[`wyuzhi/MiVibe-Remote`](https://github.com/wyuzhi/MiVibe-Remote)、[`godarrenw/mi_remote_control`](https://github.com/godarrenw/mi_remote_control)、[`zhangtuansia/MiCoding`](https://github.com/zhangtuansia/MiCoding)、[`leowzz/axonkey`](https://github.com/leowzz/axonkey)，并基于 [`rvaiya/keyd`](https://github.com/rvaiya/keyd) 实现 Ubuntu 原生单设备隔离映射。
