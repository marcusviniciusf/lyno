# Entrelinha — direção visual

Modo: operação. Refinamento de AppKit existente. Manter controles e cores semânticas do macOS, com temas herdados do sistema.

## Janela de Configurações — 30/11/2026

Janela fixa de 720 × 650, conteúdo sob a titlebar transparente, margem de 18 e raio de 14 nos cartões. Aparência segue o sistema por padrão, com override Claro/Escuro persistido.

Hierarquia: cabeçalho com marca, chips de estado (acessibilidade e destino do texto) e o interruptor "Revisar ao digitar"; prévia de sublinhados; pipeline Onde → Motor → Privacidade → Visual, com um ponto animado sobre a linha; painel (drawer) com a página do nó selecionado; rodapé com Geral, Permissões e versão.

- Cada nó mostra o valor atual ("3 de 3 ativos", modelo, destino, tema). O selecionado ganha anel no ícone e título semibold.
- Ícones: 14 símbolos de linha desenhados em AppKit a partir da mesma geometria SVG da prévia (`preview/modern.html`), traço 1.7, pontas e junções arredondadas. Ficam em `Sources/EntrelinhaApp/Icons.swift`.
- Páginas com função real: Apps e sites (liga/desliga por app, persistido em `review.disabledApps`), Motor (OpenCode, executável, modelo, atualizar modelos, verificar serviço, salvar), Privacidade (destino do texto, limite de 4.000 caracteres, sem histórico), Aparência (Sistema/Claro/Escuro) e Permissões (status do macOS, verificar novamente, abrir Ajustes).
- Ortografia por `NSSpellChecker` e RuleEngine PT/EN aparecem como planejados; nenhuma tela promete função inexistente.
- Textos em PT/EN via `L.t`; corpo 12–13, títulos 17, caminhos em monoespaçada 10,5–11,5, espaçamento 8/10/14.
- Cores: `windowBackgroundColor`, `textBackgroundColor`, `separatorColor`, `labelColor` e `secondaryLabelColor`. Marca em indigo/púrpura; sublinhados semânticos em vermelho, laranja e azul.
- Evidência: `docs/evidence/settings-*.png`, gerada por `Entrelinha --render-settings <png> --page <p> [--dark|--light]`.

### Histórico — configurações nativas até 27/10/2026

Janela fixa de 680 × 540, margem 28, título de seção de 22 pontos semibold, corpo 13, detalhes 12. Fonte do sistema; caminhos em monoespaçada de 11–12. Espaçamento 8/14/18/20.

Hierarquia: título e contexto curto; abas Geral/OpenCode/Acessibilidade; informação de estado e ação Salvar. Estado da permissão combina texto e cor. A interface não promete revisão funcionando, offline validado ou credenciais testadas.

Idiomas: seguir sistema por padrão, override PT/EN imediato. IDs e caminhos não são traduzidos. Modelos carregam em background e preservam a seleção. Estados de carga, falha, vazio e sucesso disponíveis.

## Prévia navegável — 27/10/2026

Superfície demonstrativa em `preview/index.html`, independente do app nativo. Mantém fonte do sistema, cores semânticas aproximadas, ícone existente e tons claro/escuro seguindo o sistema. Campo com sublinhados de 3px e painel lateral de correção/melhoria/reescrita; abaixo de 760px o painel passa para baixo do campo. Configurações demonstram Geral/OpenCode/Acessibilidade, com recursos futuros explicitamente identificados. Exemplos determinísticos PT/EN; nenhuma inferência, envio de texto ou alteração do app. Não representa geometria ou compatibilidade de integração real.

### Direção moderna — 30/11/2026

`preview/modern.html` consolida a direção aprovada: pipeline de etapas, drawer por etapa, chips de privacidade, prévia de sublinhados, ícones de linha e tema claro/escuro. As páginas de Ortografia, Regras e motores planejados (Apple Intelligence, Ollama, nuvem, endpoint custom) permanecem apenas na prévia até as fases correspondentes do roadmap.

### Painel contextual — referência aprovada em 27/10/2026

Prévia substitui painel lateral por popover junto ao trecho sublinhado, com original riscado e substituição destacada na mesma linha, Aceitar/Ignorar e ações Corrigir/Melhorar/Reescrever. Usar esta direção na futura integração nativa; comportamento e geometria reais ainda exigem validação. Tradução permanece fora do MVP.

### App nativo — v0.0.6, 27/10/2026

O `NativeReview` usa a mesma direção: card de 420 pontos ancorado no trecho, abas no topo, chip de categoria em vermelho/laranja, original riscado com substituição em verde, explicação de 12 pontos, Aceitar/Ignorar e Desfazer. Corpo rola acima de 320 pontos; card limitado a 520. Botão primário mantém preenchimento verde escuro nos dois temas. Capturas em `docs/evidence/`. Ainda não validado dentro do Aside: geometria de ancoragem, bordas de tela e primeiro clique sem ativar o app.
