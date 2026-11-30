# Entrelinha — status

Atualizado: 2026-11-30 08:49 -03

## Trabalho atual

- ENT-029 concluída: repositório Git criado e versão inicial enviada.
- GitHub: [marcusviniciusf/entrelinha](https://github.com/marcusviniciusf/entrelinha), privado.
- Branch `main` rastreia `origin/main`; commit inicial `0dafa84`.

## Código e ambiente

- Versionados: README, AGENTS, PRD, design, Swift, prévia, evidências, pesquisa e tasks.
- Ignorados: `work/` (builds, diagnósticos locais e saídas de testes), `.DS_Store` e arquivos locais de credenciais.
- Serviço da prévia `http://127.0.0.1:8773/preview/`: não verificado nesta atualização.
- Build/app em execução: não verificados nesta atualização.
- Após o commit de status/backlog, o diretório local e `origin/main` ficam sincronizados.

## Validação

- `rtk proxy git diff --cached --check` — passou.
- `rtk proxy tasks check` — passou, 29 tarefas sem inconsistências.
- `rtk proxy gh repo view marcusviniciusf/entrelinha` — confirmou repo privado e branch padrão `main`.
- `rtk proxy git ls-remote --heads origin main` — confirmou o push inicial na branch remota `main`.
- Busca por padrões comuns de tokens/chaves nos arquivos de texto fora de `work/` — nenhum resultado.

## Próximo passo

Retomar ENT-022: validar sugestões no campo sintético do Aside, em primeiro plano. O teste foi adiado pelo usuário; não há aceite ponta a ponta ainda. WhatsApp e ZapFast também aguardam validação individual.

## Contexto do produto

Assistente pessoal PT/EN no campo real. OpenCode é a conexão inicial; o provedor selecionado pode receber o texto. Modelos locais, API keys diretas e release pública são evoluções futuras. Ver [PRD](../PRD.md), [DESIGN](../DESIGN.md), [ENT-022](research/ENT-022-inline-review.md) e backlog.
