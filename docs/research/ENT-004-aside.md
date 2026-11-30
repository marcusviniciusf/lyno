# ENT-004 — Aside: prova inicial de campos

24/10/2026. Status: parcial; não encerra ENT-004.

Ambiente: Aside 1.0.1022.1. Página local `work/editor-fixture.html`, servida em 127.0.0.1:8771. Documento sintético com input, textarea, contenteditable com strong e campo de senha sintético. Sem scripts externos, envio ou armazenamento pela página.

## Observado com Computer Use

- Acessibilidade expõe input, textarea e contenteditable como campos editáveis separados.
- O campo de senha aparece como secure text field; seu conteúdo não foi usado no teste.
- Selecionar apenas “has” e digitar “have” alterou a frase sem substituir o campo inteiro. Desfazer restaurou “has”.
- Selecionar “terminamos” e digitar “terminou” preservou quebra de linha, acentos e emoji no textarea.
- Selecionar “go” e digitar “goes” atualizou o contenteditable; o nó de texto permaneceu separado na árvore. Isso não prova preservação de strong no DOM, ainda não inspecionado.

## Limites

São ações do mecanismo Computer Use já autorizado, não de um binário Entrelinha. Não comprovam permissões próprias, AXObserver, geometria de intervalos ou extensão instalada. Nenhum sublinhado foi implementado.

Ainda validar seleção/cursor resultantes, preservação de formatação no DOM, desfazer no textarea/contenteditable, scroll, zoom, composição, múltiplas linhas, stale suggestions e acesso por código próprio.

A página foi aberta numa nova aba. Nenhuma mensagem, publicação ou formulário externo foi enviado. Não salvar conteúdo de abas pessoais nas evidências do projeto.
