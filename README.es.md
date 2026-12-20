# Chajda · 찾다

[English](README.md) · [한국어](README.ko.md) · [日本語](README.ja.md) · [简体中文](README.zh-Hans.md) · [繁體中文](README.zh-Hant.md) · **Español** · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português (Brasil)](README.pt-BR.md)

[Alpsoft Inc.](https://alpsoft.io) · [MIT](LICENSE)

Chajda es una aplicación gratuita y de código abierto para buscar archivos y carpetas por nombre en tu Mac. El motor de búsqueda está escrito en Rust y la interfaz en SwiftUI.

![Resultados de buscar cafe en nombres que incluyen Café](Docs/search-en.png)

## Instalación

Requiere macOS 14 o posterior. Funciona en Mac con chip de Apple o procesador Intel y ofrece una interfaz en 30 idiomas. La aplicación está firmada con Developer ID y certificada por Apple. [Descargar el ZIP](https://github.com/leopard627/Chajda/releases/latest)

```sh
brew tap leopard627/tap
brew trust --cask leopard627/tap/chajda
brew install --cask leopard627/tap/chajda
open -a Chajda
```

Si descargas el ZIP, descomprímelo y mueve Chajda.app a Aplicaciones. Si usas una versión de Homebrew sin el comando trust, omite la segunda línea.

## Cómo buscar

La búsqueda abarca inicialmente el escritorio, Documentos y Descargas. Puedes añadir carpetas desde la barra lateral. Chajda busca en los nombres y deja fuera el contenido de los archivos.

Escribe cafe para encontrar Café o informe pdf para ver solo los PDF cuyo nombre incluya informe. Para buscar el nombre coreano 견적서 también puedes escribir sus consonantes iniciales ㄱㅈㅅ o teclear ruswjrtj con el teclado en inglés.

**Atajo global** — Está desactivado inicialmente. Pulsa ⌘, y elige una combinación como ⌥ Espacio en los ajustes de búsqueda. El panel aparece en el escritorio actual de la pantalla donde está el puntero y conserva la búsqueda de la ventana principal. Selecciona con las flechas, pulsa Espacio para usar Vista Rápida, Retorno para abrir, ⌘Retorno para ver en Finder o Esc para cerrar.

**Privacidad** — Puedes incluir archivos ocultos en los ajustes de búsqueda. El índice se guarda en texto sin cifrar en tu Mac. Al desactivar el guardado del índice, se borra la copia local.

[Compilar desde el código fuente (en inglés)](README.md#build-from-source) · [MIT](LICENSE) · [THIRD-PARTY.txt](THIRD-PARTY.txt)
