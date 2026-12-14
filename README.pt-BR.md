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

<p align="center"><em>As telas abaixo mostram a versão em desenvolvimento. O Homebrew e o ZIP instalam a prévia 0.1.0.</em></p>

<p align="center">
  <img src="docs/images/correction-pt.png" width="47%" alt="O Lyno sugere trocar teh por the e permite aceitar, ignorar ou corrigir tudo.">
  <img src="docs/images/rewrite-pt.png" width="47%" alt="Três maneiras de avisar que o rascunho está pronto, em tom claro, conciso ou profissional">
</p>

O Lyno sublinha possíveis erros nos campos compatíveis. Abra uma sugestão para aceitar ou ignorar a correção. Você pode desfazer a mudança ou selecionar uma frase e comparar até três versões antes de aplicar uma reescrita.

### Um exemplo em cada idioma

| Ao digitar | Sugestão |
| --- | --- |
| A gente **terminamos** o rascunho. | A gente **terminou** o rascunho. |
| She **have** finished the draft. | She **has** finished the draft. |

**Comece sem conta.** Selecione Somente local para usar as regras do Lyno e a ortografia do macOS. A reescrita com IA é opcional.

## Instalar

**macOS 14 ou posterior** · Apple Silicon e Intel · [Prévia pública 0.1.0](https://github.com/marcusviniciusf/lyno/releases/tag/preview-0.1.0)

```sh
brew install --cask marcusviniciusf/tap/lyno
```

Para instalar manualmente, [baixe o ZIP](https://github.com/marcusviniciusf/lyno/releases/download/preview-0.1.0/Lyno-0.1.0.zip), compare o SHA-256 com o [valor publicado](https://github.com/marcusviniciusf/lyno/releases/download/preview-0.1.0/checksums.txt), descompacte e mova **Lyno.app** para Aplicativos.

> [!IMPORTANT]
> A prévia tem assinatura local e **ainda não foi notarizada pela Apple**. Se o macOS bloquear a primeira abertura, confira o arquivo e leia o aviso em **Ajustes do Sistema → Privacidade e Segurança** antes de escolher **Abrir Mesmo Assim**. A versão universal inclui Intel, mas os testes foram feitos em Apple Silicon.

### Primeiros passos

Na versão em desenvolvimento, experimente a correção de uma frase no próprio Mac. Para repetir o exercício, abra **Ajustes → Visão geral → Ver demonstração**.

<p align="center">
  <img src="docs/images/welcome-pt.png" width="42%" alt="Boas-vindas com a sugestão de trocar terminamos por terminou">
  <img src="docs/images/overview-pt.png" width="55%" alt="Visão geral com controles de revisão, idioma, aparência e motores">
</p>

1. Autorize o Lyno em **Ajustes do Sistema → Privacidade e Segurança → Acessibilidade**. Com esse acesso, o Lyno pode revisar o campo em foco e aplicar as correções que você aceitar.
2. Em **Ajustes → Apps**, confira se o Editor de Texto está ativo. Em **Visão geral**, ligue **Revisar ao digitar**.
3. Digite `A gente terminamos o rascunho.` em um documento novo. Abra a sugestão e troque **terminamos** por **terminou**. Em inglês, experimente `I has finished the draft.`

O fluxo de correção foi testado no Editor de Texto e em uma página de teste no Chrome. O suporte depende do campo. Se aparecer apenas o contador de sugestões, clique nele para abrir o cartão. Confira a [compatibilidade por editor](docs/COMPATIBILITY.md).

| Atalho padrão | Ação |
| --- | --- |
| <kbd>⌃</kbd> <kbd>⌥</kbd> <kbd>E</kbd> | Abrir sugestões |
| <kbd>⌃</kbd> <kbd>⌥</kbd> <kbd>R</kbd> | Reescrever a seleção com o motor de IA configurado |
| <kbd>⌃</kbd> <kbd>⌥</kbd> <kbd>P</kbd> | Pausar ou retomar a revisão |

Personalize as teclas em **Ajustes → Atalhos**. Também dá para adicionar palavras ao dicionário e desativar regras individuais.

## Escolher um motor

Em **Ajustes → Motores**, escolha separadamente como corrigir enquanto digita e como reescrever uma seleção. Para começar sem conta ou chave, escolha **Somente local** para correção.

| Motor | Uso | Destino do texto |
| --- | --- | --- |
| Somente local | Ortografia e regras sem IA | Seu Mac |
| Apple Intelligence | IA ativada em um Mac compatível com macOS 26 ou posterior | Seu Mac |
| API compatível com OpenAI | Chave própria ou servidor como Ollama ou LM Studio | Servidor configurado |
| OpenCode | Integração com uma instalação existente | Provedor e modelo escolhidos no OpenCode |

<details>
<summary>Ver os motores e os testes com frases de exemplo</summary>

<img src="docs/images/engine-pt.png" alt="Motores de correção e reescrita com testes independentes" width="680">

</details>

### Usar sua própria chave

1. Em **Motores → API**, escolha um provedor ou informe uma URL compatível com Chat Completions.
2. Informe o modelo e a chave. Confira o endereço antes de clicar em **Verificar**. O teste envia uma frase de exemplo e pode gerar cobrança.
3. Clique em **Salvar** e selecione **API (padrão OpenAI)** para correção, reescrita ou ambas. As duas operações compartilham o modelo dessa conexão.

### Reescrita offline experimental

Na versão em desenvolvimento para Apple Silicon, abra **Motores → Neste Mac → Baixar e usar**. O Qwen3.5 4B ocupa 2,74 GB e exige cerca de 5,5 GB livres durante a instalação. Ele roda sob demanda para seleções de até 1.400 bytes em UTF-8. Você pode removê-lo pelo mesmo painel. [Medições e licenças](docs/research/offline-rewrite.md)

## Privacidade

- O Lyno revisa o campo em foco nos apps habilitados. Ignora campos de senha, conteúdo protegido e textos acima de 4.000 unidades UTF-16. Na primeira configuração, escolha **Todos os apps compatíveis** (inclusive novos) ou **Somente apps selecionados**. As escolhas anteriores são preservadas. A detecção de apps sensíveis conhecidos não cobre todos os casos.
- Pela barra de menus, pause, exclua um app ou bloqueie um domínio e seus subdomínios. Esse controle depende de o navegador informar o domínio pela Acessibilidade. Para garantir o bloqueio, exclua o navegador inteiro. Reverta em **Ajustes → Apps**.
- No modo automático, **Permitir serviços externos** começa desligado. Ative em **Apps** para usar OpenCode, API ou LanguageTool com texto real. O OpenCode usa o provedor configurado, que define a retenção.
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
