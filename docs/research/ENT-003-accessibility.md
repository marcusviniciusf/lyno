# ENT-003 — diagnóstico de permissão nativa

24/10/2026. Status: parcial; permissão concedida e confirmada no app.

- Xcode e Swift estão disponíveis. Nenhuma dependência foi instalada.
- `swift work/accessibility-preflight.swift` retornou trustedForCurrentHost=false, requestedPermission=false, readAnyWindow=false.
- App de diagnóstico criado em `work/EntrelinhaProbe.app`, fonte em `spikes/macos-accessibility/main.swift`, identificado por dev.entrelinha.accessibility-probe e assinado ad hoc localmente.
- A janela foi aberta via Computer Use e confirmou acesso ainda não concedido. Não foi acionado o botão de solicitar acesso.
- O app verifica exclusivamente a própria autorização. Não contém leitura ou substituição de texto de outros aplicativos, chamadas de rede ou integração com OpenCode.
- Há botões para solicitar acesso e verificar novamente. O pedido de acesso depende de autorização do usuário.

A permissão concedida ao Computer Use não estabelece permissão para o Entrelinha. Da mesma forma, aprovar este diagnóstico não valida geometria, leitura ou alteração nos apps reais.

Próxima prova: após autorização de acesso, implementar observação restrita a campos sintéticos nos alvos explicitamente escolhidos, sem ler conversas existentes ou enviar mensagens.

## Atualização: permissão concedida

O usuário autorizou solicitar Acessibilidade para Entrelinha Probe. O botão de solicitar foi acionado. Nos Ajustes, EntrelinhaProbe estava ativado; após “Verificar novamente”, o próprio app confirmou “Acesso concedido a este app”. Nenhuma outra permissão foi alterada pelo agente. Isso confirma somente a autorização do diagnóstico, não leitura, geometria ou substituição em WhatsApp/ZapFast.
