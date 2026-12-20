# Chajda · 찾다

[English](README.md) · [한국어](README.ko.md) · [日本語](README.ja.md) · **简体中文** · [繁體中文](README.zh-Hant.md) · [Español](README.es.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português (Brasil)](README.pt-BR.md)

[Alpsoft Inc.](https://alpsoft.io) · [MIT](LICENSE)

Chajda（찾다）是一款免费开源的 Mac 文件搜索工具。它使用 Rust 搜索引擎和 SwiftUI 界面，在本机按名称查找文件和文件夹。

![输入 cafe 查找文件名中含有 Café 的文件](Docs/search-en.png)

## 安装

支持 macOS 14 及以上版本，适用于 Apple 芯片和 Intel Mac。界面支持 30 种语言。应用已使用开发者 ID 签名并通过 Apple 公证。 [下载 ZIP 压缩包](https://github.com/leopard627/Chajda/releases/latest)

```sh
brew tap leopard627/tap
brew trust --cask leopard627/tap/chajda
brew install --cask leopard627/tap/chajda
open -a Chajda
```

解压后，将 Chajda.app 拖到“应用程序”文件夹。也可以用上面的 Homebrew 命令安装。如果旧版 Homebrew 没有 trust 命令，请跳过第二行。

## 如何搜索

默认搜索桌面、文稿和下载文件夹。可以在侧边栏添加其他文件夹。搜索范围仅限名称，不包括文件内容。

输入 cafe 可以找到 Café。输入 report pdf 可以筛选出文件名中含有 report 的 PDF。搜索韩文文件名时，输入首辅音 ㄱㅈㅅ 或在英文键盘下输入 ruswjrtj 都能找到 견적서。

**全局快捷键**默认关闭。按 ⌘, 打开搜索设置，选择 ⌥ Space 等组合键。搜索面板会出现在指针所在屏幕的当前桌面上，主窗口的搜索条件会保留。用方向键选择文件，按空格键预览，按回车键打开，按 ⌘Return 在访达中显示，按 Esc 关闭面板。

**隐私** — 如需搜索隐藏文件，请在搜索设置中开启相应选项。索引默认以明文保存在本机，关闭索引保存功能会删除已保存的副本。

[从源代码构建（英文）](README.md#build-from-source) · [MIT](LICENSE) · [THIRD-PARTY.txt](THIRD-PARTY.txt)
