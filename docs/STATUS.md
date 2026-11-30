# Entrelinha — status

Atualizado: 2026-11-30 15:25 -03

## Trabalho atual

- Fase 0 do roadmap concluída: base open source pronta para receber as próximas fases.
- Janela de Configurações redesenhada a partir da direção aprovada em `preview/modern.html`: cabeçalho com chips de estado, prévia de sublinhados, pipeline Onde → Motor → Privacidade → Visual, drawer por etapa e rodapé com Geral/Permissões.
- 14 ícones de linha desenhados em AppKit a partir da mesma geometria SVG da prévia (`Sources/EntrelinhaApp/Icons.swift`).
- Apps e sites agora tem liga/desliga por app, persistido em `review.disabledApps` e respeitado pelo `NativeReview`.
- Aparência Sistema/Claro/Escuro persistida em `ui.appearance`.
- Páginas de Ortografia, Regras e motores planejados existem apenas na prévia; o app não promete função inexistente.

## Código e ambiente

- `EntrelinhaCore` não importa AppKit e concentra contrato, parsing e validação.
- `EntrelinhaApp` mantém Accessibility, painéis, menu, configurações e chamadas ao OpenCode.
- Settings em AppKit puro, sem dependências externas; ícones são vetores desenhados em runtime.
- Novo modo de evidência: `Entrelinha --render-settings <png> --page apps|engine|privacy|appearance|general|permissions [--dark|--light]`.
- Artefato local: `work/Entrelinha.app` (ignorado pelo git).

## Validação

- `swift build` — passou, sem avisos.
- `swift test` — 17 testes, 0 falhas.
- `./scripts/bundle.sh` — montou e assinou `work/Entrelinha.app`; `codesign --verify --strict` passou.
- `--render-settings` gerou as seis páginas em claro e a página de apps em escuro.
- App empacotado aberto de verdade e capturado por `screencapture -l`: título, semáforos, chips, pipeline, drawer e rodapé renderizam como no desenho.
- Evidência em `docs/evidence/settings-apps-light.png`, `settings-apps-dark.png` e `settings-engine-light.png`.
- Nada commitado nesta atualização.

## Próximo passo

- Fase 1 do roadmap: anchors `prefix`/`original`/`suffix`, rebase de offsets, ignore list persistente, dicionário pessoal, enums e `RuleEngine` PT/EN.
- Fazer o primeiro push e confirmar o workflow de CI verde no GitHub.
- O aceite no campo real (ENT-022, WhatsApp e ZapFast) continua pendente e é independente da Fase 0.
