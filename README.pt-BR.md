# TabView: prévia das janelas no Dock do Mac

App grátis e open source para Mac que mostra uma prévia de cada janela quando você passa o mouse sobre um app no Dock. [English](README.md) · [Site](https://rafabitt.com.br/tabview/pt/)

Aponte para o ícone de um app no Dock e um pequeno painel mostra uma imagem de cada janela desse app. Clique numa imagem e exatamente essa janela vem para a frente. É só isso que o TabView faz.

![TabView mostrando quatro janelas de um app acima do Dock](docs/assets/preview-pt-BR.png)

O TabView é grátis e open source (licença MIT). Ele fica na barra de menus e não tem ícone próprio no Dock.

## Download

**[Baixar o TabView.dmg](https://github.com/rafabittt/tabview/releases/latest/download/TabView.dmg)** (versão mais recente, macOS 14 Sonoma ou superior, Apple silicon e Intel).

Abra o DMG, arraste o TabView para Aplicativos e abra. O TabView é assinado com Developer ID e notarizado, então o macOS abre normalmente.

Se o TabView for útil para você, [dê uma star no GitHub](https://github.com/rafabittt/tabview). Isso ajuda mais gente a encontrá-lo.

## O que dá para fazer no painel

- Clicar numa janela para trazê-la para a frente. Janelas minimizadas voltam ao normal.
- Passar o mouse numa janela para ver os botões de minimizar e fechar.
- Clicar com o botão do meio para fechar a janela.
- Rolar quando o app tem mais janelas do que cabem.
- Usar as setas para mudar a seleção, Return para abrir a janela selecionada e Esc para fechar o painel. O app em que você estava digitando continua com o foco do teclado.

Janelas minimizadas aparecem esmaecidas, com uma pequena etiqueta, depois das janelas abertas.

## Ajustes

Abra os Ajustes pelo ícone da barra de menus.

- Abrir ao iniciar sessão
- Pausar prévias
- Espera antes da primeira prévia (de 0 a 1 segundo)
- Tamanho da miniatura: Pequena, Média ou Grande
- Quantas janelas mostrar antes de o painel rolar
- Setas, Return e Esc ligados ou desligados
- Nunca mostrar prévia: apps que o TabView deve ignorar
- Procurar atualizações automaticamente (ligado por padrão)

## Atualizações

O TabView se atualiza com o [Sparkle](https://sparkle-project.org). Ele procura uma vez por dia e, quando há versão nova, avisa no topo do menu da barra de menus. Você também pode escolher Procurar Atualizações… no menu quando quiser, ou desligar a busca diária nos Ajustes. As atualizações são os mesmos DMGs assinados e notarizados publicados em [Releases](https://github.com/rafabittt/tabview/releases), e cada uma também é assinada com a chave de atualização do mantenedor.

## Permissões, e por quê

O TabView pede duas permissões. Ele pede na primeira vez que abre, e você também pode abrir o pedido pelo ícone da barra de menus (Configurar Permissões…).

**Acessibilidade** (obrigatória). O TabView usa para perceber em qual ícone do Dock o mouse está, listar as janelas do app e trazer para a frente, minimizar ou fechar a janela escolhida. Também faz as setas funcionarem com o painel aberto. Sem ela, o TabView não faz nada.

**Gravação de Tela** (opcional). O TabView usa só para tirar pequenas imagens das janelas para o painel. As imagens ficam na memória e nunca são salvas no disco nem enviadas para lugar nenhum. Sem ela, você vê uma lista com os títulos das janelas. Em versões recentes do macOS, o sistema pode perguntar de tempos em tempos se o TabView pode continuar gravando a tela. Esse lembrete vem do macOS, não do TabView.

Para permitir:

1. Abra Ajustes do Sistema › Privacidade e Segurança › Acessibilidade e ligue o TabView.
2. Abra Ajustes do Sistema › Privacidade e Segurança › Gravação de Tela e Áudio do Sistema e ligue o TabView.
3. Se o macOS pedir para fechar e abrir o TabView de novo, faça isso (a janela de boas-vindas tem o link Reabrir o TabView).

O TabView não coleta nada. O único acesso à internet é a busca de atualizações (uma vez por dia, pode ser desligada), que baixa o arquivo `https://raw.githubusercontent.com/rafabittt/tabview/main/appcast.xml`.

## Sem instalar nada

O macOS também mostra todas as janelas abertas de um app: [mantenha a tecla Control pressionada, clique no ícone do app no Dock e escolha Mostrar Todas as Janelas](https://support.apple.com/pt-br/guide/mac-help/mchlb7beb9af/26/mac/26), ou pressione Control e a seta para baixo para o app que você está usando. As janelas se espalham pela tela. O TabView mostra as janelas num pequeno painel ao lado do ícone do Dock quando você passa o mouse, parecido com as miniaturas da barra de tarefas do Windows.

## O que ele não faz

- Não substitui o alternador de apps (Command-Tab) e não tem widgets.
- Usa só APIs públicas do macOS, com quatro exceções opcionais, buscadas na hora de usar: `_AXUIElementGetWindow` encontra o número de uma janela (sem ela, as janelas são comparadas por posição e título), `_AXUIElementCreateWithRemoteToken` encontra janelas em outras mesas (Spaces) e em tela cheia (sem ela, aparecem só as janelas da mesa atual e as minimizadas), `SLSCopySpacesForWindows` deixa de fora janelas escondidas que não estão em mesa nenhuma, e `SLSHWCaptureWindowList` tira a imagem de janelas minimizadas e de outras mesas (sem ela, elas mostram a imagem da última vez que estiveram na tela).
- Janelas de outras mesas e em tela cheia aparecem com a marca "Outra mesa" e com a imagem, mesmo se foram abertas antes do TabView. Clicar numa delas leva você até a mesa dela.

## Requisitos

macOS 14 Sonoma ou superior.

## Compilar

Você precisa do Xcode e do [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```sh
brew install xcodegen
git clone https://github.com/rafabittt/tabview.git
cd tabview
tools/build.sh                     # build Release, assinado com o Developer ID do mantenedor
TABVIEW_ADHOC=1 tools/build.sh     # build Release com assinatura ad hoc, para qualquer pessoa
```

O app fica em `build.noindex/Build/Products/Release/TabView.app`. Copie para `/Applications` antes de dar as permissões, porque o macOS liga as permissões ao local e à assinatura do app.

Rodar os testes:

```sh
xcodegen generate
xcodebuild test -project TabView.xcodeproj -scheme TabView \
  -derivedDataPath build.noindex CODE_SIGN_IDENTITY=- DEVELOPMENT_TEAM=
```

Versões assinadas e notarizadas saem de `tools/release.sh` (só o mantenedor). O site em `docs/` é gerado por `python3 tools/site/build.py`.

## Créditos

Feito por [Rafael Bittencourt](https://github.com/rafabittt) (TabView · by [rafabittt](https://github.com/rafabittt)).

Atualizações pelo [Sparkle](https://sparkle-project.org) (licença MIT).

## Mais apps grátis

Outros apps de Mac grátis e open source do mesmo autor: [rafabitt.com.br](https://rafabitt.com.br/).

## Licença

MIT. Veja [LICENSE](LICENSE).
