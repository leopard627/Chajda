# Chajda · 찾다

English · [한국어](README.ko.md)

Find files and folders by name on your Mac. Type Korean initials, leave out spaces, or keep typing when the keyboard is still set to English. Chajda runs locally with a Rust search engine and a SwiftUI interface.

![Chajda showing similar names for a misspelled Korean filename, using sample files](Docs/search-en.png)

## Install

macOS 14 or later · Apple Silicon and Intel · English and Korean

**Version 0.2.0 is not Apple-notarized.** macOS may block the prebuilt app. To build locally with Homebrew and Xcode, use the following commands. Homebrew installs Rust as a build dependency.

```sh
brew tap leopard627/tap
brew trust --formula leopard627/tap/chajda-source
brew install --formula leopard627/tap/chajda-source
chajda
```

If you already use rustup, you can replace the install line with `HOMEBREW_CHAJDA_RUST_BIN="$(dirname "$(rustup which cargo)")" brew install --formula --with-local-rust leopard627/tap/chajda-source`. Use `brew uninstall leopard627/tap/chajda-source` to remove this build.

### Prebuilt app

```sh
brew tap leopard627/tap
brew trust --cask leopard627/tap/chajda
brew install --cask leopard627/tap/chajda
open -a Chajda
```

The trust step applies only to the Chajda cask. On older Homebrew versions without a `trust` command, skip that line.

Alternatively, download the universal ZIP from [Releases](https://github.com/leopard627/Chajda/releases/latest) and move Chajda.app to Applications. To update or remove a Homebrew installation, use `brew upgrade --cask leopard627/tap/chajda` or `brew uninstall --cask leopard627/tap/chajda`. Use `--zap` with uninstall to remove the index and preferences too.

Allow access to the folders you want to search. Chajda starts with Desktop, Documents and Downloads. Add a folder from the sidebar or right-click a location to remove it from search. Chajda follows the app language selected in macOS Language & Region settings.

## Search

| Try | What it finds |
| --- | --- |
| `견적서` | Names including `견 적 서`, in either composed or decomposed Unicode |
| `ㄱㅈㅅ` | Korean initial consonants, including `견적서` and `기준서` |
| `ruswjrtj` | The literal text plus the Korean two-set keyboard equivalent `견적서` |
| `견젹서` | A similar spelling such as `견적서` when exact search is empty |
| `report pdf` | PDFs whose names contain “report” |
| `.xlsx` | All files with that extension |

Spaces are ignored inside a name. Use a final space and a dotted extension to filter by any extension. Similar-name search allows one changed Korean jamo in a query of at least three syllables, or one substituted ASCII letter in a word of at least five letters. You can disable it in Search Settings.

## Keyboard

| Shortcut | Action |
| --- | --- |
| ⌥ Space | Show search from any app while Chajda is running |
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

Closing the window keeps the menu bar item and file watcher running. If another app owns ⌥ Space, use the menu bar item or release the shortcut and relaunch Chajda.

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

`make demo` renders a screenshot with temporary example files. `CHAJDA_PROBE=1 Scripts/demo.sh` checks the shortcut registration, preview panel, background lifetime and window reopening on a logged-in Mac. Quit other copies first to free the shortcut. Normal tests use temporary files. The optional `CHAJDA_SAMPLE=1 make test` reads filenames in the three default locations and reports aggregate counts and timings.

[MIT license](LICENSE) · [Third-party notices](THIRD-PARTY.txt)
