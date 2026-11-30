# ENT-020 — fechamento e reabertura

24/10/2026.

Usuário relatou encerramento ao acionar Abrir Entrelinha no menu. Não foi encontrado relatório .ips de Entrelinha no diretório consultado. O código mantinha uma NSWindow sem NSWindowController e com isReleasedWhenClosed no valor padrão true. A Apple orienta explicitamente false para Swift/ARC para evitar liberação duplicada. Correção: isReleasedWhenClosed=false nas janelas principal e de configurações, ambas retidas pelo controlador do app.

Validação na versão corrigida: fechar configurações, fechar janela principal, reabrir pela ação showWindow compartilhada por Abrir Entrelinha/Sobre/reabertura do app e abrir configurações novamente; processo permaneceu ativo. Configurações também reabertas após reiniciar o processo. Não houve nova falha observada. A captura CUA não expôs o menu extra do sistema, portanto o teste da ação compartilhada não é uma captura direta do clique físico no ícone da barra.

Fonte: https://developer.apple.com/documentation/appkit/nswindow/isreleasedwhenclosed
