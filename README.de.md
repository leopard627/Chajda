# Chajda · 찾다

[English](README.md) · [한국어](README.ko.md) · [日本語](README.ja.md) · [简体中文](README.zh-Hans.md) · [繁體中文](README.zh-Hant.md) · [Español](README.es.md) · [Français](README.fr.md) · **Deutsch** · [Português (Brasil)](README.pt-BR.md)

[Alpsoft Inc.](https://alpsoft.io) · [MIT](LICENSE)

Chajda ist eine kostenlose Open-Source-App für den Mac. Sie durchsucht Datei- und Ordnernamen lokal mit einer in Rust geschriebenen Suchmaschine. Die Oberfläche basiert auf SwiftUI.

![Die Suche nach cafe findet Dateinamen mit Café](Docs/search-en.png)

## Installation

Ab macOS 14 auf Macs mit Apple-Chip oder Intel-Prozessor. Die Oberfläche ist in 30 Sprachen verfügbar. Die App ist mit einer Developer ID signiert und von Apple beglaubigt. [ZIP-Datei laden](https://github.com/leopard627/Chajda/releases/latest)

```sh
brew tap leopard627/tap
brew trust --cask leopard627/tap/chajda
brew install --cask leopard627/tap/chajda
open -a Chajda
```

Entpacke die ZIP-Datei und verschiebe Chajda.app in den Ordner „Programme“. Wenn du Homebrew verwendest und deine Version den Befehl trust noch nicht kennt, überspringe die zweite Zeile.

## Dateien finden

Chajda durchsucht zunächst die Ordner „Schreibtisch“, „Dokumente“ und „Downloads“. In der Seitenleiste kannst du weitere Ordner hinzufügen. Dateiinhalte werden nicht durchsucht.

Mit strasse findest du Straße, mit cafe auch Café. Gib bericht pdf ein, um nur PDF-Dateien mit bericht im Namen anzuzeigen. Für den koreanischen Namen 견적서 genügen die Anfangskonsonanten ㄱㅈㅅ oder die Eingabe ruswjrtj mit englischer Tastaturbelegung.

**Globaler Kurzbefehl** — Öffne mit ⌘, die Sucheinstellungen und wähle zum Beispiel ⌥ Leertaste. Anfangs ist der Kurzbefehl deaktiviert. Das Suchfeld erscheint im aktuellen Space auf dem Bildschirm mit dem Mauszeiger. Die Suche im Hauptfenster bleibt erhalten. Wähle mit den Pfeiltasten einen Treffer aus. Die Leertaste öffnet die Vorschau, die Eingabetaste die Datei. Mit ⌘Eingabetaste zeigst du sie im Finder an. Esc schließt das Suchfeld.

**Datenschutz** — Versteckte Dateien kannst du in den Sucheinstellungen einbeziehen. Der Index wird im Klartext auf deinem Mac gespeichert. Wenn du das Speichern deaktivierst, wird die gespeicherte Kopie gelöscht.

[Aus dem Quellcode bauen (Englisch)](README.md#build-from-source) · [MIT](LICENSE) · [THIRD-PARTY.txt](THIRD-PARTY.txt)
