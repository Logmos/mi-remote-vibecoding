VERSION ?= 1.0.0

.PHONY: help test deb install uninstall reload clean

help:
	@echo "可用目标:"
	@echo "  make test       - 校验全部脚本语法与 CLI 运行"
	@echo "  make deb        - 构建标准 Ubuntu .deb 软件包 (dist/)"
	@echo "  make install    - 从源码在本机安装并启用（普通用户运行）"
	@echo "  make reload     - 校验并热重载 config/mi-remote.conf"
	@echo "  make uninstall  - 从本机卸载回滚（普通用户运行）"
	@echo "  make clean      - 清理构建产物"

test:
	@for f in scripts/*.sh packaging/*.sh; do bash -n "$$f" && echo "OK: $$f"; done
	@python3 -m py_compile scripts/mi-remote && echo "OK: scripts/mi-remote"
	@python3 scripts/mi-remote --help >/dev/null && echo "OK: mi-remote --help"

deb: test
	@VERSION=$(VERSION) ./packaging/build-deb.sh

install:
	@./scripts/install.sh

reload:
	@./scripts/reload.sh

uninstall:
	@./scripts/uninstall.sh

clean:
	@rm -rf dist build scripts/__pycache__
