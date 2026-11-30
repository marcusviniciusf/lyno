# Entrelinha

Assistente pessoal de escrita PT/EN para macOS, com revisão no campo real dos aplicativos e navegador.

- Requisitos atuais: [PRD v0.5](PRD.md).
- Estado e limites: [STATUS](docs/STATUS.md).
- Backlog: `tasks/entrelinha/tasks.json`; consultar com `tasks list`, `tasks next` e `tasks check` nesta pasta.
- Primeiro motor: OpenCode. Ambientes alvo: Aside, WhatsApp e ZapFast.
- Protótipo nativo: `spikes/macos-accessibility/`; artefato local: `work/Entrelinha.app`.
- Evidência visual do card nativo: `docs/evidence/`; regenerar com `Entrelinha.app/Contents/MacOS/Entrelinha --render-popover <png> [--tab ...] [--lang ...]`.

Há menu, ícone, configurações, integração OpenCode e código de revisão inline. Backend testado com texto sintético; fluxo completo no campo real ainda não aceito. API key direta, modelo local e publicação pública ficam para depois. Acessibilidade pode precisar de nova autorização após recompilar com assinatura ad hoc. Não há início automático no login.
