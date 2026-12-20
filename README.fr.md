# Chajda · 찾다

[English](README.md) · [한국어](README.ko.md) · [日本語](README.ja.md) · [简体中文](README.zh-Hans.md) · [繁體中文](README.zh-Hant.md) · [Español](README.es.md) · **Français** · [Deutsch](README.de.md) · [Português (Brasil)](README.pt-BR.md)

[Alpsoft Inc.](https://alpsoft.io) · [MIT](LICENSE)

Chajda est une application libre et gratuite qui retrouve les fichiers et dossiers de votre Mac par leur nom. Son moteur de recherche est écrit en Rust et son interface en SwiftUI.

![La recherche cafe trouve les fichiers dont le nom contient Café](Docs/search-en.png)

## Installation

Compatible avec macOS 14 ou version ultérieure sur les Mac à puce Apple et les Mac Intel. L’interface est disponible en 30 langues. L’application est signée avec un certificat Developer ID et notariée par Apple. [Télécharger l’archive ZIP](https://github.com/leopard627/Chajda/releases/latest)

```sh
brew tap leopard627/tap
brew trust --cask leopard627/tap/chajda
brew install --cask leopard627/tap/chajda
open -a Chajda
```

Si vous utilisez le fichier ZIP, décompressez-le et déplacez Chajda.app dans Applications. Si votre version de Homebrew ne propose pas la commande trust, sautez la deuxième ligne.

## Rechercher un fichier

La recherche porte d’abord sur le Bureau, les Documents et les Téléchargements. Ajoutez d’autres dossiers depuis la barre latérale. Seuls les noms sont indexés pour la recherche, pas le contenu des fichiers.

Tapez cafe pour trouver Café, ou devis pdf pour ne voir que les PDF dont le nom contient devis. Pour retrouver le nom coréen 견적서, vous pouvez saisir ses consonnes initiales ㄱㅈㅅ ou taper ruswjrtj avec un clavier anglais.

**Raccourci global** — Désactivé par défaut. Appuyez sur ⌘, et choisissez une combinaison comme ⌥ Espace dans les réglages de recherche. Le panneau s’ouvre sur le bureau actuel de l’écran où se trouve le pointeur. La fenêtre principale conserve sa recherche. Sélectionnez un fichier avec les flèches, puis appuyez sur Espace pour le prévisualiser, Retour pour l’ouvrir, ⌘Retour pour l’afficher dans le Finder ou Échap pour fermer le panneau.

**Confidentialité** — Vous pouvez inclure les fichiers masqués dans les réglages de recherche. L’index est enregistré en clair sur votre Mac. Si vous désactivez son enregistrement, la copie locale est supprimée.

[Compiler à partir des sources (en anglais)](README.md#build-from-source) · [MIT](LICENSE) · [THIRD-PARTY.txt](THIRD-PARTY.txt)
