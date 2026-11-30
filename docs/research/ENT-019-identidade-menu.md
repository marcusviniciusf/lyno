# ENT-019 — nome, ícone e barra de menus

24/10/2026. App atualizado para Entrelinha, executável e nomes do bundle alinhados. Artefato: work/Entrelinha.app. Versão 0.0.2; bundle identifier original mantido. Diagnóstico anterior preservado em work/EntrelinhaProbe.app, encerrado durante a atualização.

Ícone próprio criado com formas vetoriais em AppKit: três linhas, com destaque entre duas linhas. Fonte: spikes/macos-accessibility/generate-icon.swift. PNG em assets/Entrelinha.png; ICNS completo incorporado ao bundle. Não foi necessário gerar uma imagem por IA para este símbolo geométrico.

NSStatusItem retido enquanto o app executa. Ícone monocromático template adapta-se à barra do sistema. Menu: abrir Entrelinha, verificar acessibilidade e sair. Fechar a janela não encerra o processo; não foi configurada inicialização automática com o Mac.

Validação: compilação Swift, assinatura local verificada, nome confirmado via Computer Use, ícone inspecionado, estado do próprio NSStatusItem confirmou item visível, janela do botão visível e abertura do menu. Evidência sintética em work/entrelinha-ui-state.json. Após fechar a janela, pgrep confirmou processo ainda ativo. O mecanismo de captura mostrou somente a janela do diagnóstico, portanto não há screenshot da barra inteira nesta validação.

A atualização deixou AXIsProcessTrusted=false. O Entrelinha renomeado necessita nova concessão de Acessibilidade; nenhuma concessão foi feita automaticamente. O app continua sendo diagnóstico, sem corretor inline ou envio de texto.
