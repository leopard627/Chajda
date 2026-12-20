# Chajda · 찾다

[English](README.md) · [한국어](README.ko.md) · [日本語](README.ja.md) · [简体中文](README.zh-Hans.md) · **繁體中文** · [Español](README.es.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português (Brasil)](README.pt-BR.md)

[Alpsoft Inc.](https://alpsoft.io) · [MIT](LICENSE)

Chajda（찾다）是免費、開放原始碼的 Mac 搜尋工具。透過 Rust 搜尋引擎和 SwiftUI 介面，直接在 Mac 上依名稱尋找檔案和檔案夾。

![輸入 cafe 找到名稱含有 Café 的檔案](Docs/search-en.png)

## 安裝

適用於配備 Apple 晶片或 Intel 處理器的 Mac，需使用 macOS 14 或以上版本。介面支援 30 種語言。App 已使用開發者 ID 簽署並通過 Apple 公證。 [下載 ZIP 檔](https://github.com/leopard627/Chajda/releases/latest)

```sh
brew tap leopard627/tap
brew trust --cask leopard627/tap/chajda
brew install --cask leopard627/tap/chajda
open -a Chajda
```

解壓縮後，將 Chajda.app 拖到「應用程式」檔案夾。也可以使用上方的 Homebrew 指令。如果舊版 Homebrew 沒有 trust 指令，請略過第二行。

## 搜尋方式

預設搜尋桌面、文件和下載項目。你可以從側邊欄加入其他檔案夾。搜尋只比對名稱，不會讀取檔案內容。

輸入 cafe 就能找到 Café。輸入 report pdf 可找出名稱含有 report 的 PDF。要找韓文的「견적서」，也可以輸入開頭子音 ㄱㅈㅅ，或在英文輸入模式下輸入 ruswjrtj。

**全域快速鍵**預設為關閉。按 ⌘, 開啟搜尋設定，選擇 ⌥ Space 等組合鍵。搜尋面板會顯示在游標所在螢幕的目前桌面上，主視窗的搜尋條件會保留。用方向鍵選取檔案，按空白鍵預覽、Return 開啟、⌘Return 在 Finder 中顯示、Esc 關閉面板。

**隱私權** — 若要搜尋隱藏檔案，請在搜尋設定中啟用此選項。索引預設以純文字儲存在這台 Mac 上。關閉儲存索引的功能後，已儲存的副本也會刪除。

[從原始碼建置（英文）](README.md#build-from-source) · [MIT](LICENSE) · [THIRD-PARTY.txt](THIRD-PARTY.txt)
