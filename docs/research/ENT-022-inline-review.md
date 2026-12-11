# ENT-022 — revisão real: implementação em validação

24/10/2026. Status: in_progress. Não declarar aceitação inline.

## Implementado

- NativeReview: monitora o campo editável ativo de Aside, WhatsApp e ZapFast, com ativação explícita; pausa por padrão ao iniciar o app. Bloqueia campos seguros/protegidos e campos maiores que 4.000 unidades UTF-16. Não lê a árvore inteira de conversas.
- Análise após pausa de 1,2 segundo; cancela processo anterior e rejeita respostas de versão antiga quando o texto ou campo muda.
- OpenCodeReview: usa executável e modelo das configurações. Cria sessão própria em Application Support/Entrelinha/ReviewWorkspace, confirma regras deny-all e localização, valida transporte JSON e resultado estruturado. Tenta interromper e remover a sessão própria ao terminar/cancelar. Não altera configuração global do OpenCode.
- Respostas distinguem correction e improvement, com explicação e trecho exato. Originais ausentes/repetidos são descartados. Até três reescritas são oferecidas, preservando idioma/intenções conforme o prompt. Qualidade continua sujeita à revisão humana.
- Sublinhados nativos em painéis transparentes, traço de 3 pontos; vermelho para correção e laranja para melhoria. Intervalos são mapeados com AXBoundsForRange por caracteres compostos para evitar desenhar sobre quebras de linha. Geometria depende do editor.
- Indicador junto ao campo abre painel com aplicar/ignorar e opções de reescrita. Substituição verifica texto e seleção antes de escrever; usa AXSelectedText ou colagem no editor, sem Enter, com restauração do clipboard quando não houve alteração concorrente. Desfazer explícito tem verificação do texto esperado.

## Painel contextual — v0.0.6, 27/10/2026

- O painel-lista de 420×500 foi substituído por um popover contextual ancorado no trecho sublinhado, seguindo a direção aprovada em ENT-026/PRD §24. Não é painel lateral.
- Conteúdo: abas Corrigir/Melhorar/Reescrever com contagem, categoria em vermelho (correção) ou laranja (melhoria), original riscado em cinza + substituição em verde na mesma linha, explicação curta e ações Aceitar/Ignorar.
- Clicar num sublinhado abre o item correspondente; setas ‹ › percorrem sugestões da mesma categoria; Ignorar remove o traço e avança; Desfazer aparece quando há alteração anterior.
- Reescritas listam tom e texto com "Usar esta versão"; o corpo rola quando passa de 320 pontos e o card é limitado a 520.
- Janela `nonactivatingPanel` com `acceptsFirstMouse`, para não tirar o foco do editor de destino; o app não passa a primeiro plano.
- Tipografia: 10–15 pontos, cores semânticas, accent verde #206547 (claro) e verde claro no escuro; preenchimento do botão primário permanece escuro para manter contraste nos dois temas.
- Renderização determinística para evidência: `Entrelinha.app/Contents/MacOS/Entrelinha --render-popover <png> [--tab correction|improvement|rewrite] [--lang pt|en] [--light|--dark]`.

### Evidência visual desta versão

| Arquivo | Conteúdo |
| --- | --- |
| `docs/archive/evidence/ent-022-popover-pt-correcao.png` | aba Corrigir, original riscado, Aceitar/Ignorar, desfazer |
| `docs/archive/evidence/ent-022-popover-pt-melhoria.png` | aba Melhorar, categoria laranja, contador 1/2 |
| `docs/archive/evidence/ent-022-popover-pt-reescrita.png` | três reescritas com quebra de linha |
| `docs/archive/evidence/ent-022-popover-en-claro.png` | inglês em aparência clara |

Essas capturas vêm do código nativo (mesma função que monta o popover real), não da prévia HTML. Elas provam composição e hierarquia visual, **não** provam ancoragem geométrica correta nem interação dentro do Aside.


## Evidência já obtida

- Build Swift 0.0.5 compilou e recebeu assinatura local; 0.0.6 recompilou com o popover contextual e assinatura ad hoc válida.
- Testes de transporte JSON, trecho ausente, trecho repetido, offsets Unicode e erro de provedor passaram. Fonte em work/review-tests/main.swift.
- Chamada real ao OpenCode usando duas frases sintéticas retornou 2 sugestões e 3 reescritas. Resultado sintético em work/review-tests/live-synthetic.json.
- Consulta independente de localização confirmou que POST /api/session aceita location.directory e deny-all. Sessão de sondagem sem texto foi removida.
- Acessibilidade renovada para a compilação atual; o usuário confirmou Touch ID.

## Validação pendente

A automação CUA consegue selecionar/editar o campo da janela do Aside sem tornar Aside o app em primeiro plano do macOS. A revisão automática acompanha o app realmente em primeiro plano. Sondagens somente de bundle ID indicaram WhatsApp/OpenCode como apps ativos enquanto a janela sintética do Aside era operada pela automação. Foi solicitado ao usuário deixar o campo sintético do Aside em primeiro plano para validar o fluxo real. Não registrar o clique CUA como confirmação de overlay/aplicação.

Ainda faltam confirmar visualmente sublinhado/painel, aplicar/ignorar/desfazer, reescritas e foco/rolagem no Aside; testar WhatsApp e ZapFast separadamente; endurecer IME, geometria, concorrência e retenção/limpeza de sessões. Não há evidência de compatibilidade universal.

Pendências específicas do popover contextual: validar posicionamento acima/abaixo do trecho em janelas reais, comportamento com campo perto da borda da tela, primeiro clique sem ativar o app, alternância de abas com foco no editor e o fato de a assinatura ad hoc exigir nova autorização de Acessibilidade após recompilar.

## Limites materiais

Revisão envia o texto do campo ativo ao provedor do modelo escolhido. Sessões temporárias podem persistir no OpenCode se a tentativa de remoção falhar. O fallback de colagem e reescrita de campos ricos exige QA de formatação. Não prometer precisão, ausência de retenção ou suporte de editor sem teste.
