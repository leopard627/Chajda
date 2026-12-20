# Chajda · 찾다

[English](README.md) · [한국어](README.ko.md) · **日本語** · [简体中文](README.zh-Hans.md) · [繁體中文](README.zh-Hant.md) · [Español](README.es.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português (Brasil)](README.pt-BR.md)

[Alpsoft Inc.](https://alpsoft.io) · [MIT](LICENSE)

Chajda（찾다）は、Mac 上でファイルやフォルダを名前で探せる無料のオープンソースアプリです。検索エンジンは Rust、画面は SwiftUI で作られています。

![cafe で Café を含むファイルを検索した画面](Docs/search-en.png)

## インストール

macOS 14 以降、Apple シリコンと Intel に対応。表示言語は 30 言語です。Developer ID で署名し、Apple の公証を受けています。 [ZIP をダウンロード](https://github.com/leopard627/Chajda/releases/latest)

```sh
brew tap leopard627/tap
brew trust --cask leopard627/tap/chajda
brew install --cask leopard627/tap/chajda
open -a Chajda
```

ZIP を展開した場合は Chajda.app を「アプリケーション」に移動してください。Homebrew に trust コマンドがない場合は 2 行目を省略できます。

## ファイルの探し方

最初の検索対象はデスクトップ、書類、ダウンロードです。ほかのフォルダはサイドバーから追加できます。ファイルの中身は検索しません。

「cafe」で「Café」、「report pdf」で名前に report を含む PDF が見つかります。韓国語では「ㄱㅈㅅ」や英字配列のまま入力した「ruswjrtj」でも「견적서」を探せます。

**ショートカット** — 初期設定ではオフです。⌘, で検索設定を開き、⌥ Space などを選んでください。ポインタのある画面で、今の操作スペースに検索パネルが開きます。矢印キーで選択し、Space でプレビュー、Return で開く、⌘Return で Finder に表示、Esc で閉じます。メインウインドウの検索条件はそのままです。

**プライバシー** — 隠しファイルは検索設定で対象に追加できます。索引は Mac 内に平文で保存されます。索引の保存をオフにすると、保存済みの索引も削除されます。

[ソースからビルド（英語）](README.md#build-from-source) · [MIT](LICENSE) · [THIRD-PARTY.txt](THIRD-PARTY.txt)
