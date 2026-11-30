# Prova isolada de Acessibilidade

Fonte Swift nativa, sem dependências externas. Não é o aplicativo Entrelinha final.

O app só consulta AXIsProcessTrusted. A solicitação de permissão só ocorre pelo botão explícito. Não executa comandos, não lê janelas, não envia texto.

Artefato local: work/EntrelinhaProbe.app. Para compilar novamente, usar swiftc com AppKit e ApplicationServices e o Info.plist já preparado em work. Mudanças na assinatura ou caminho podem afetar a autorização no macOS.

Permissão é sensível e deve ser concedida pelo usuário, após entender o escopo.

## Build atual

Execute a partir da raiz do projeto: `rtk proxy python3 spikes/macos-accessibility/build.py`. Gera work/Entrelinha.app com nome, ícone, menu e Configurações. Não inicia o app nem solicita permissões. Fontes atuais: main.swift, Settings.swift e generate-icon.swift.

O app atual possui consultas somente de modelos e status do OpenCode em background. Não é mais exclusivamente a prova original de AXIsProcessTrusted; ainda não lê campos de outros apps. Credenciais permanecem no OpenCode.
