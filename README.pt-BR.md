# Chajda · 찾다

[English](README.md) · [한국어](README.ko.md) · [日本語](README.ja.md) · [简体中文](README.zh-Hans.md) · [繁體中文](README.zh-Hant.md) · [Español](README.es.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · **Português (Brasil)**

[Alpsoft Inc.](https://alpsoft.io) · [MIT](LICENSE)

Chajda é um aplicativo gratuito e de código aberto para buscar arquivos e pastas pelo nome no Mac. O mecanismo de busca foi escrito em Rust e a interface foi desenvolvida com SwiftUI.

![A busca por cafe encontra arquivos com Café no nome](Docs/search-en.png)

## Instalação

Requer macOS 14 ou posterior. Funciona em Macs com chip da Apple ou processador Intel e tem interface em 30 idiomas. O app é assinado com Developer ID e autenticado pela Apple. [Baixar o arquivo ZIP](https://github.com/leopard627/Chajda/releases/latest)

```sh
brew tap leopard627/tap
brew trust --cask leopard627/tap/chajda
brew install --cask leopard627/tap/chajda
open -a Chajda
```

Se baixar o ZIP, descompacte o arquivo e mova Chajda.app para a pasta Aplicativos. Se a sua versão do Homebrew não tiver o comando trust, pule a segunda linha.

## Como buscar

A busca começa nas pastas Mesa, Documentos e Downloads. Você pode adicionar outras pastas pela barra lateral. A busca considera apenas os nomes, sem ler o conteúdo dos arquivos.

Digite cafe para encontrar Café ou orcamento pdf para ver PDFs com orçamento no nome. Para encontrar o nome coreano 견적서, você também pode digitar as consoantes iniciais ㄱㅈㅅ ou usar ruswjrtj com o teclado em inglês.

**Atalho global** — Vem desativado. Pressione ⌘, para abrir os ajustes de busca e escolha uma combinação como ⌥ Espaço. O painel aparece na mesa atual da tela onde está o cursor. A busca na janela principal fica intacta. Selecione um arquivo com as setas, pressione Espaço para visualizar, Return para abrir, ⌘Return para mostrar no Finder ou Esc para fechar.

**Privacidade** — Para incluir arquivos ocultos, ative a opção nos ajustes de busca. O índice fica salvo em texto simples no Mac. Se você desativar o salvamento do índice, a cópia local será apagada.

[Compilar a partir do código-fonte (em inglês)](README.md#build-from-source) · [MIT](LICENSE) · [THIRD-PARTY.txt](THIRD-PARTY.txt)
