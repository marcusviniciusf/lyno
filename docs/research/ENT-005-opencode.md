# ENT-005 — OpenCode: primeira prova real

Data: 24/10/2026. Status: parcial; não encerra ENT-005.

## Confirmado

- OpenCode instalado: 2.0.32; serviço ativo em loopback.
- API `POST /api/session` aceita regras de permissão por sessão. Criada sessão exclusiva de teste com `action: *`, `resource: *`, `effect: deny`; a leitura posterior da sessão confirmou a regra. Configuração global não alterada.
- CLI `opencode run --session … --model … --format json` conseguiu revisar texto sintético PT/EN com opencode-go/glm-5.3-flash.
- Respostas: “I has finished” para “I have finished” e “A gente terminamos” para “A gente terminou”.
- O fluxo emitido pela CLI mostrou início e texto; o histórico não apresentou chamadas de ferramentas na resposta bem-sucedida. Isso não substitui testes adversariais das permissões.
- `--format json` entrega eventos JSON; o texto da resposta contém outro JSON. O consumidor precisa validar ambos, não confundir formato de transporte com schema garantido.

## Medida desta amostra

- Custo reportado pelo OpenCode: 0.00042845 (valor retornado pela ferramenta; não é comparação de planos do Codex).
- Tokens reportados: `{"input": 813, "output": 154, "reasoning": 459, "cache": {"read": 0, "write": 0}}`.
- Duração da mensagem: 7.187 s. Uma amostra, sem percentis ou promessa de latência.

## Limitações e achados

- opencode/glm-5.3-flash-free retornou provider.auth HTTP 403: free tier restrito ao uso dentro do OpenCode. Não houve tentativa de contornar a restrição. Usou-se o modelo já disponível opencode-go/glm-5.3-flash.
- `/openapi.json`, `/api/openapi.json` e `/api/global/health` retornaram 404 neste serviço; ausência dessas rotas não significa serviço indisponível. `/api/agent` e `/api/session` responderam.
- A sessão foi criada com localização padrão no diretório do usuário; nenhuma leitura de arquivo foi solicitada e ferramentas estavam negadas. Para produção, ainda definir diretório isolado explicitamente e política de retenção.
- JSON por prompt ainda precisa de validação de schema; a documentação consultada mistura exemplos SDK legados com a API v2. Conferir contrato real antes de implementar integração persistente.
- Ainda faltam cancelamento/descarte, adversarial de instruções no texto, isolamento de plugins/contexto, limites e nova sessão por contexto quando necessário.
- Explicações foram devolvidas em inglês, inclusive na correção PT. Definir idioma das explicações no contrato.

## Fontes

- Ajuda da CLI instalada (run/api), serviço e sessão de teste.
- https://github.com/anomalyco/opencode/blob/v2.0.32/V2_HTTP_API_AUDIT.md
- https://github.com/anomalyco/opencode/blob/v2.0.32/packages/web/src/content/docs/sdk.mdx
- https://github.com/anomalyco/opencode/blob/v2.0.32/services/www/src/docs/content/build/plugins/index.mdx

Evidência sintética completa: `work/opencode-session.json` e `work/opencode-session-messages.json`. Nenhuma conversa pessoal foi enviada ao motor.
