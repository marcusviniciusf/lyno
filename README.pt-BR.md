<p align="center">
  <img src="assets/Lyno.png" width="104" alt="">
</p>
<h1 align="center">Lyno</h1>
<p align="center">
  <strong>Revise seu texto em português e inglês no próprio campo de escrita.</strong><br>
  O Lyno fica na barra de menus do Mac. A correção básica é local e a reescrita com IA é opcional.
</p>
<p align="center">
  <a href="https://github.com/marcusviniciusf/lyno/releases/tag/preview-0.1.0"><img alt="Prévia pública 0.1.0" src="https://img.shields.io/badge/preview-0.1.0-7655eb"></a>
  <a href="#instalar"><img alt="macOS 14 ou posterior" src="https://img.shields.io/badge/macOS-14%2B-252537?logo=apple&amp;logoColor=white"></a>
  <a href="https://github.com/marcusviniciusf/homebrew-tap/blob/main/Casks/lyno.rb"><img alt="Homebrew cask" src="https://img.shields.io/badge/Homebrew-cask-fbb040?logo=homebrew&amp;logoColor=white"></a>
  <a href="https://github.com/marcusviniciusf/lyno/actions/workflows/ci.yml"><img alt="Compilação e testes" src="https://github.com/marcusviniciusf/lyno/actions/workflows/ci.yml/badge.svg?branch=main"></a>
  <a href="LICENSE"><img alt="Licença MIT" src="https://img.shields.io/badge/license-MIT-21866c"></a>
</p>
<p align="center">
  <a href="#instalar">Instalar</a> · <a href="#escolher-um-motor">Escolher um motor</a> · <a href="docs/COMPATIBILITY.md">Compatibilidade</a> · <a href="#contribuir">Contribuir</a> · <a href="README.md">English</a>
</p>

<p align="center">
  <img src="docs/images/correction-pt.png" width="47%" alt="Correção de opcao para opção com os botões Aceitar, Ignorar e Corrigir tudo">
  <img src="docs/images/rewrite-pt.png" width="47%" alt="Três maneiras de avisar que o rascunho está pronto, em tom claro, conciso ou profissional">
</p>

O Lyno sublinha possíveis erros nos campos compatíveis. Abra uma sugestão para aceitar ou ignorar a correção. Você pode desfazer a mudança ou selecionar uma frase e comparar até três versões antes de aplicar uma reescrita.

## Instalar

**macOS 14 ou posterior** · Apple Silicon e Intel · [Prévia pública 0.1.0](https://github.com/marcusviniciusf/lyno/releases/tag/preview-0.1.0)

```sh
brew install --cask marcusviniciusf/tap/lyno
```

Para instalar manualmente, [baixe o ZIP](https://github.com/marcusviniciusf/lyno/releases/download/preview-0.1.0/Lyno-0.1.0.zip), compare o SHA-256 com o [valor publicado](https://github.com/marcusviniciusf/lyno/releases/download/preview-0.1.0/checksums.txt), descompacte e mova **Lyno.app** para Aplicativos.

> [!IMPORTANT]
> A prévia tem assinatura local e **ainda não foi notarizada pela Apple**. Se o macOS bloquear a primeira abertura, confira o arquivo e leia o aviso em **Ajustes do Sistema → Privacidade e Segurança** antes de escolher **Abrir Mesmo Assim**. A versão universal inclui Intel, mas os testes foram feitos em Apple Silicon.

### Testar no Editor de Texto

1. Abra o Lyno e conceda acesso à **Acessibilidade**. O app usa essa permissão para ler o campo em foco e aplicar as alterações que você aceitar.
2. Em **Ajustes → Apps**, habilite o Editor de Texto. Em **Motor**, selecione **Somente local** para testar sem conta.
3. Digite `A gente terminamos o rascunho.` em um documento novo. Abra a sugestão e troque **terminamos** por **terminou**. Em inglês, experimente `I has finished the draft.`

O fluxo de correção foi testado no Editor de Texto e em uma página de teste no Chrome. O suporte ao Slack é parcial. Confira a [compatibilidade por editor](docs/COMPATIBILITY.md).

| Atalho padrão | Ação |
| --- | --- |
| <kbd>⌃</kbd> <kbd>⌥</kbd> <kbd>E</kbd> | Abrir sugestões |
| <kbd>⌃</kbd> <kbd>⌥</kbd> <kbd>R</kbd> | Reescrever a seleção com o motor de IA configurado |
| <kbd>⌃</kbd> <kbd>⌥</kbd> <kbd>P</kbd> | Pausar ou retomar a revisão |

Personalize as teclas em **Ajustes → Atalhos**. Também dá para adicionar palavras ao dicionário e desativar regras individuais.

## Escolher um motor

**A correção básica funciona sem OpenCode e sem chave de API.** Para reescrever, escolha um motor de IA em **Ajustes → Motor**.

| Motor | Uso | Destino do texto |
| --- | --- | --- |
| Somente local | Ortografia e regras sem IA | Seu Mac |
| Apple Intelligence | IA ativada em um Mac compatível com macOS 26 ou posterior | Seu Mac |
| API compatível com OpenAI | Chave própria ou servidor como Ollama ou LM Studio | Servidor configurado |
| OpenCode | Integração com uma instalação existente | Provedor e modelo escolhidos no OpenCode |

### Usar sua própria chave

1. Selecione **API compatível com OpenAI**. Escolha um provedor como OpenRouter ou Groq, ou informe uma URL base compatível com Chat Completions.
2. Preencha o identificador do modelo disponível na sua conta e a chave do provedor. Confira o endereço antes do teste.
3. Clique em **Verificar** para enviar uma frase de exemplo. Se funcionar, clique em **Salvar**. O provedor pode cobrar pelas chamadas.

<details>
<summary>Ver os ajustes de API com um endereço de exemplo</summary>

<img src="docs/images/engine-pt.png" alt="Ajustes do Lyno com URL personalizada, modelo, chave vazia e botões Verificar e Salvar" width="640">

</details>

## Privacidade

- O Lyno revisa o campo em foco nos apps habilitados. Ignora campos de senha, conteúdo protegido e textos acima de 4.000 unidades UTF-16. Ao habilitar um navegador, a revisão pode atuar em vários sites.
- Motores remotos podem receber texto **enquanto você digita**. Para manter a revisão no Mac, escolha **Somente local** e deixe o LanguageTool desligado. Essa integração opcional usa um servidor próprio.
- As chaves ficam nas Chaves do macOS. O cliente de API exige HTTPS para endereços remotos e recusa redirecionamentos. Um servidor local pode encaminhar o texto conforme sua configuração.
- O Lyno não coleta dados de uso. A verificação de atualizações é opcional. Consulte a [política de segurança](SECURITY.md) para relatar vulnerabilidades em privado.

## Contribuir

[Relate um erro](https://github.com/marcusviniciusf/lyno/issues/new?template=bug.yml), [compartilhe um teste de editor](https://github.com/marcusviniciusf/lyno/issues/new?template=app-compatibility.yml) ou [sugira uma melhoria](https://github.com/marcusviniciusf/lyno/issues/new?template=feature.yml). Inclua as versões do macOS e do app, uma frase fictícia e os resultados esperado e observado. Evite mensagens reais e chaves de API.

### Compilar no Mac

Com Xcode ou Command Line Tools instalado, execute

```sh
git clone https://github.com/marcusviniciusf/lyno.git
cd lyno
swift test
./scripts/bundle.sh release
open work/Lyno.app
```

O SwiftPM instala a dependência KeyboardShortcuts. Uma nova compilação com assinatura local pode exigir outra autorização de Acessibilidade. Consulte o [guia de contribuição](CONTRIBUTING.md) para entender a assinatura e enviar alterações.

[Planejamento](docs/ROADMAP.md) · [Requisitos](PRD.pt-BR.md) · [Design](DESIGN.pt-BR.md) · [Estado do projeto](docs/STATUS.md) · [Licença MIT](LICENSE)
