# Quick Phrase

Quick Phrase 是一个 macOS 快捷语句输入工具，用于保存经常重复输入的提示词、命令和文本，并在当前光标位置快速插入。

## 当前功能

- 新增、编辑和删除快捷语句
- 按名称或内容搜索
- 本地 JSON 文件保存
- 使用 `⌃⌥Space` 显示置顶窗口
- 使用 `⌘⇧Return` 将当前内容插入光标位置
- 支持 `{{变量名}}` 占位符和应用内预设变量
- 支持完整界面与可拖动的缩小版界面

## 环境要求

- macOS 13 或更高版本
- Xcode 27.2 或更高版本
- Swift 6 或更高版本

## 运行

```bash
swift run
```

## 测试

```bash
swift test
```

## 生成安装包

执行完整打包流程：

```bash
make package
```

生成的安装包位于：

```text
dist/QuickPhrase-0.1.0.dmg
```

也可以分别执行：

```bash
make test
make verify
make app
make dmg
```

默认使用本机临时签名。正式分发时，可以传入 Apple Developer 签名身份：

```bash
make package SIGNING_IDENTITY="Developer ID Application: Your Name (TEAMID)"
```

首次使用“插入当前光标”时，需要在“系统设置 -> 隐私与安全性 -> 辅助功能”中允许应用控制其他应用。

快捷语句保存在：

```text
~/Library/Application Support/QuickPhrase/phrases.json
```

预设变量保存在：

```text
~/Library/Application Support/QuickPhrase/variables.json
```
