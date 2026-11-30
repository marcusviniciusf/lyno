# ENT-011 — configurações OpenCode

24/10/2026. Implementação parcial, autorizada diretamente pelo usuário antes das demais integrações do MVP.

Disponível no menu e no atalho Cmd+vírgula: caminho do executável OpenCode, modelo editável/listado, carregar modelos, testar serviço e salvar. API key continua gerenciada pelo OpenCode; não foi implementado armazenamento de credenciais próprias nem integração com provedores diretos.

Consultas executadas em background, controles de consulta desabilitados durante a operação, tempo limite de 15s e rejeição de resposta se o executável mudar. Nenhum prompt de inferência é enviado por estes botões. Modelos são salvos no UserDefaults do bundle juntamente com o caminho, sem segredos. O corretor ainda não consome essas preferências: integração permanece pendente.

Validação via Computer Use: carregou 38 modelos reais; dropdown exibiu identificadores; serviço reportado pelo OpenCode; seleção opencode-go/glm-5.3-flash salva; configuração preservada após encerrar e reabrir o app; caminho inexistente recusado sem salvar. Janela inspecionada visualmente, sem recortes do conteúdo.

Limites: teste do serviço usa opencode service status, não valida uma chamada ao modelo ou API key. Offline não validado. Falta integrar configuração ao motor real do corretor e ampliar a cobertura de erros de autenticação/modelo. ENT-011 permanece in_progress.
