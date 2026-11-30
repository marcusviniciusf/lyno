# Entrelinha — status

Atualizado: 2026-11-30 19:40 -03

## Trabalho atual

- Dois commits criados: `a677c1e chore: move to SwiftPM with CI, license, and native settings window` e `e51ace5 docs: record the settings design, evidence, and preview`.
- Fase 0 concluída: pacote SwiftPM, `LICENSE` MIT, `scripts/bundle.sh`, CI e testes de contrato.
- Janela de Configurações redesenhada a partir de `preview/modern.html`: cabeçalho com chips, prévia de sublinhados, pipeline Onde → Motor → Privacidade → Visual, drawer por etapa e 14 ícones desenhados em AppKit.
- Fase 1 (core) concluída: anchors `prefix`/`original`/`suffix`, `SuggestionStore` com rebase, `IgnoreList` por hash de sentença, `PersonalDictionary`, categorias em enum e `RuleEngine` com 6 regras PT/EN.
- OpenCode agora recebe instrução para devolver `prefix` e `suffix`; o app usa o range resolvido para sublinhar e aplicar e mantém ignores entre edições.

## Código e ambiente

- `EntrelinhaCore` não importa AppKit: contrato, resolução, store, ignore list, dicionário, regras, parsing e validação.
- `EntrelinhaApp` mantém Accessibility, painéis, menu, configurações e chamadas ao OpenCode.
- Aparência Sistema/Claro/Escuro em `ui.appearance`; apps ligados/desligados em `review.disabledApps`; ignores em `review.ignoredKeys` (somente hashes).
- Artefato local: `work/Entrelinha.app` (ignorado pelo git).

## Validação

- `swift build` — passou, sem avisos.
- `swift test` — 61 testes, 0 falhas.
- `./scripts/bundle.sh` — montou e assinou `work/Entrelinha.app`; `codesign --verify --strict` passou.
- `--render-popover` e `--render-settings` geraram PNGs a partir do bundle.
- App empacotado aberto e capturado por `screencapture -l` na rodada anterior; sem mudança visual desde então.
- Evidência de Settings em `docs/evidence/settings-*.png`.
- Fase 1 ainda não foi commitada.

## Próximo passo

- Ligar `SuggestionStore` ao fluxo de aceitar no app para eliminar a re-revisão (F5) e expor o dicionário pessoal na interface.
- Rodar o primeiro push e confirmar o workflow de CI verde no GitHub.
- O aceite no campo real (ENT-022, WhatsApp e ZapFast) continua pendente.
