SHELL := /bin/zsh

APP_NAME ?= QuickPhrase
APP_DISPLAY_NAME ?= Quick Phrase
PRODUCT_BUNDLE_IDENTIFIER ?= com.catnum.quickphrase
VERSION ?= 0.1.0
MIN_MACOS_VERSION ?= 13.0
SIGNING_IDENTITY ?= -
SWIFT_FLAGS ?=

DIST_DIR ?= dist
APP_PATH := $(DIST_DIR)/$(APP_DISPLAY_NAME).app
DMG_PATH := $(DIST_DIR)/QuickPhrase-$(VERSION).dmg

.DEFAULT_GOAL := help
.PHONY: help test verify build app sign dmg package clean

help:
	@printf '%s\n' \
		'可用命令：' \
		'  make test       运行核心测试' \
		'  make verify     运行测试并构建 Release 版本' \
		'  make build      构建 Release 二进制文件' \
		'  make app        生成 Quick Phrase.app' \
		'  make sign       对应用进行本机临时签名' \
		'  make dmg        生成可安装的 DMG 文件' \
		'  make package    执行完整打包流程，等同于 make dmg' \
		'  make clean      删除构建和打包产物'

test:
	swift test $(SWIFT_FLAGS)

verify:
	$(MAKE) test
	$(MAKE) build

build:
	swift build -c release $(SWIFT_FLAGS)

app: build
	@set -eu; \
	bin_dir="$$(swift build -c release --show-bin-path $(SWIFT_FLAGS))"; \
	rm -rf "$(APP_PATH)"; \
	mkdir -p "$(APP_PATH)/Contents/MacOS" "$(APP_PATH)/Contents/Resources"; \
	cp "$$bin_dir/$(APP_NAME)" "$(APP_PATH)/Contents/MacOS/$(APP_NAME)"; \
	printf '%s\n' \
		'<?xml version="1.0" encoding="UTF-8"?>' \
		'<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">' \
		'<plist version="1.0">' \
		'<dict>' \
		'    <key>CFBundleDisplayName</key>' \
		'    <string>$(APP_DISPLAY_NAME)</string>' \
		'    <key>CFBundleExecutable</key>' \
		'    <string>$(APP_NAME)</string>' \
		'    <key>CFBundleIdentifier</key>' \
		'    <string>$(PRODUCT_BUNDLE_IDENTIFIER)</string>' \
		'    <key>CFBundleName</key>' \
		'    <string>$(APP_DISPLAY_NAME)</string>' \
		'    <key>CFBundlePackageType</key>' \
		'    <string>APPL</string>' \
		'    <key>CFBundleShortVersionString</key>' \
		'    <string>$(VERSION)</string>' \
		'    <key>CFBundleVersion</key>' \
		'    <string>$(VERSION)</string>' \
		'    <key>LSMinimumSystemVersion</key>' \
		'    <string>$(MIN_MACOS_VERSION)</string>' \
		'    <key>NSHighResolutionCapable</key>' \
		'    <true/>' \
		'</dict>' \
		'</plist>' > "$(APP_PATH)/Contents/Info.plist"; \
	printf '已生成 %s\n' "$(APP_PATH)"

sign: app
	codesign --force --deep --sign "$(SIGNING_IDENTITY)" "$(APP_PATH)"

dmg: sign
	@set -eu; \
	rm -f "$(DMG_PATH)"; \
	hdiutil create \
		-volname "$(APP_DISPLAY_NAME)" \
		-srcfolder "$(APP_PATH)" \
		-ov \
		-format UDZO \
		"$(DMG_PATH)" >/dev/null; \
	printf '已生成 %s\n' "$(DMG_PATH)"

package: dmg

clean:
	rm -rf "$(DIST_DIR)"
	swift package clean
