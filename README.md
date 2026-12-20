# Chajda · 찾다

**English** · [한국어](README.ko.md) · [日本語](README.ja.md) · [简体中文](README.zh-Hans.md) · [繁體中文](README.zh-Hant.md) · [Español](README.es.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português (Brasil)](README.pt-BR.md)

[Alpsoft Inc.](https://alpsoft.io) · [MIT](LICENSE)

Find files and folders by name on your Mac. Type Korean initials, leave out spaces, or keep typing when the keyboard is still set to English. Chajda runs locally with a Rust search engine and a SwiftUI interface.

![Chajda showing Café files for a search for cafe](Docs/search-en.png)

## Install

macOS 14 or later · Apple Silicon and Intel · 30 languages

The universal app is signed with Developer ID and notarized by Apple. Install it from Homebrew or [download the ZIP](https://github.com/leopard627/Chajda/releases/latest).

```sh
brew tap leopard627/tap
brew trust --cask leopard627/tap/chajda
brew install --cask leopard627/tap/chajda
open -a Chajda
```

The trust step applies only to the Chajda cask. On older Homebrew versions without a `trust` command, skip that line.

If you downloaded the ZIP, move Chajda.app to Applications. To update or remove a Homebrew installation, use `brew upgrade --cask leopard627/tap/chajda` or `brew uninstall --cask leopard627/tap/chajda`. Use `--zap` with uninstall to remove the index and preferences too.

Allow access to the folders you want to search. Chajda starts with Desktop, Documents and Downloads. Add a folder from the sidebar or right-click a location to remove it from search. Chajda follows the app language selected in macOS Language & Region settings.

### Optional local build with Homebrew

This alternative requires Xcode. Homebrew installs Rust as a build dependency.

```sh
brew tap leopard627/tap
brew trust --formula leopard627/tap/chajda-source
brew install --formula leopard627/tap/chajda-source
chajda
```

If you already use rustup, you can replace the install line with `HOMEBREW_CHAJDA_RUST_BIN="$(dirname "$(rustup which cargo)")" brew install --formula --with-local-rust leopard627/tap/chajda-source`. Use `brew uninstall leopard627/tap/chajda-source` to remove this build.

## Languages

The app follows your macOS language preference. Choose a different language for Chajda in **System Settings → General → Language & Region → Applications**, then reopen the app.

Arabic, Bengali, Chinese (Simplified and Traditional), Czech, Danish, Dutch, English, Finnish, French, German, Greek, Hebrew, Hindi, Hungarian, Indonesian, Italian, Japanese, Korean, Malay, Norwegian Bokmål, Polish, Portuguese (Brazil), Romanian, Russian, Spanish, Swedish, Thai, Turkish, Ukrainian and Vietnamese. Arabic and Hebrew use a right-to-left layout.

## Search

| Try | What it finds |
| --- | --- |
| `견적서` | Names including `견 적 서`, in either composed or decomposed Unicode |
| `ㄱㅈㅅ` | Korean initial consonants, including `견적서` and `기준서` |
| `ruswjrtj` | The literal text plus the Korean two-set keyboard equivalent `견적서` |
| `견젹서` | A similar spelling such as `견적서` when exact search is empty |
| `cafe`, `strasse`, `dang` | Café, Straße, Đặng |
| `سلام`, `שלום` | Arabic and Hebrew names with optional vowel marks |
| `report pdf` | PDFs whose names contain “report” |
| `.xlsx` | All files with that extension |

Relevance sorting puts original spelling ahead of accent-insensitive matches. The engine uses additional search keys for Latin and Greek accents, select letter variants, Arabic vowel marks and Hebrew niqqud. It preserves Japanese voicing marks and Indic vowel signs. Spaces are ignored inside a name. Use a final space and a dotted extension to filter by any extension. Similar-name search allows one changed Korean jamo in a query of at least three syllables, or one substituted ASCII letter in a word of at least five letters. You can disable it in Search Settings.

## Keyboard

Use the global shortcut to open a compact search panel on the current Space, on the display under your pointer. Type right away. Press Esc, click outside or use the shortcut again to dismiss it. Your main window keeps its search and filters. Quick search shows up to 200 matches from all indexed locations. For more results or filters, open the main window from the menu bar.

| Shortcut | Action |
| --- | --- |
| Global shortcut | Off by default. Choose ⌥ Space or another combination to open search from other apps. |
| ⌘F | Focus search |
| ↑ ↓ | Select a result |
| Space | Toggle Quick Look after selecting a row with the mouse or arrow keys |
| ⌘Y | Toggle Quick Look while typing |
| Return / ⌘O | Open |
| ⌘Return | Show in Finder |
| ⌥⌘C | Copy path |
| ⇧⌘O | Add locations |
| ⌘R | Refresh index |
| ⌘, | Search settings |
| ⌘Q | Quit |

Closing the window keeps the menu bar item and file watcher running. Choose **Global shortcut** at the bottom of the start screen or in Search Settings (⌘,). If another app has registered your new combination, the previous working shortcut stays active. Select **Off** to release it. Users upgrading from 0.2.x can re-enable ⌥ Space here.

## Privacy

Search indexes filenames, paths, types, dates and sizes. It skips dotfiles and common developer directories by default. It does not follow symlinks inside indexed folders or search file contents. Previewing a file passes it to macOS Quick Look. Chajda has no accounts, analytics or network service.

The index is saved by default as plaintext in a user-only directory at `~/Library/Application Support/io.alpsoft.chajda/index-v1.json`. On startup, cached results are available while Chajda refreshes the index. Turning off **Save index** removes the saved copy. File changes are tracked using FSEvents. Press ⌘R after reconnecting external storage if needed.

## Build from source

Install Xcode with Swift 5.10 or later and a current stable Rust toolchain. The first build downloads the dependencies pinned in Cargo.lock.

```sh
git clone https://github.com/leopard627/Chajda.git
cd Chajda
make test
make build
open dist/Chajda.app
```

For a local universal build, run `rustup target add aarch64-apple-darwin x86_64-apple-darwin` and `make universal`. Local builds use ad hoc signing. The Rust static library is linked through a C interface. Run `make engine` before using Swift Package Manager directly.

`make demo` renders a screenshot with temporary example files. `CHAJDA_PROBE=1 Scripts/demo.sh` checks the shortcut registration, preview panel, background lifetime, foreground app, keyboard focus, quick results and reopening on a logged-in Mac. The probe reserves two test combinations temporarily and checks conflict handling and release. Normal tests use temporary files. The optional `CHAJDA_SAMPLE=1 make test` reads filenames in the three default locations and reports aggregate counts and timings.

[MIT license](LICENSE) · [Third-party notices](THIRD-PARTY.txt)
