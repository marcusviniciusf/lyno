# Entrelinha — configurações nativas

Modo: operação. Refinamento de AppKit existente. Manter controles e cores semânticas do macOS, com temas herdados do sistema.

Janela fixa de 680 × 540, margem 28, título de seção de 22 pontos semibold, corpo 13, detalhes 12. Fonte do sistema; caminhos em monoespaçada de 11–12. Espaçamento 8/14/18/20.

Hierarquia: título e contexto curto; abas Geral/OpenCode/Acessibilidade; informação de estado e ação Salvar. Estado da permissão combina texto e cor. A interface não promete revisão funcionando, offline validado ou credenciais testadas.

Idiomas: seguir sistema por padrão, override PT/EN imediato. IDs e caminhos não são traduzidos. Modelos carregam em background e preservam a seleção. Estados de carga, falha, vazio e sucesso disponíveis.

## Prévia navegável — 27/10/2026

Superfície demonstrativa em `preview/index.html`, independente do app nativo. Mantém fonte do sistema, cores semânticas aproximadas, ícone existente e tons claro/escuro seguindo o sistema. Campo com sublinhados de 3px e painel lateral de correção/melhoria/reescrita; abaixo de 760px o painel passa para baixo do campo. Configurações demonstram Geral/OpenCode/Acessibilidade, com recursos futuros explicitamente identificados. Exemplos determinísticos PT/EN; nenhuma inferência, envio de texto ou alteração do app. Não representa geometria ou compatibilidade de integração real.

### Painel contextual — referência aprovada em 27/10/2026

Prévia substitui painel lateral por popover junto ao trecho sublinhado, com original riscado e substituição destacada na mesma linha, Aceitar/Ignorar e ações Corrigir/Melhorar/Reescrever. Usar esta direção na futura integração nativa; comportamento e geometria reais ainda exigem validação. Tradução permanece fora do MVP.

### App nativo — v0.0.6, 27/10/2026

O `NativeReview` usa a mesma direção: card de 420 pontos ancorado no trecho, abas no topo, chip de categoria em vermelho/laranja, original riscado com substituição em verde, explicação de 12 pontos, Aceitar/Ignorar e Desfazer. Corpo rola acima de 320 pontos; card limitado a 520. Botão primário mantém preenchimento verde escuro nos dois temas. Capturas em `docs/evidence/`. Ainda não validado dentro do Aside: geometria de ancoragem, bordas de tela e primeiro clique sem ativar o app.
