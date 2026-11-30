# Inspeção inicial e limites da prévia

Inspeção estática do Grammarly Desktop 1.203.0, instalado no Mac. REA 6.5.0 executado pelo Node 26 já existente, sem alterar configuração do Codex ou do OpenCode.

Evidência REA: `ev_67a686c40b0faf269a50064f1c22abf1c054d3277fa88e80410cc5f621775226`.
SHA-256 do pacote inventariado: `0499426e924d4e5f3f38c0cd096ad692bbf3ab29c858bda7d58420e52727e8de`.
O inventário retornou 837 nós, 1123 ocorrências e 961 relações. Evidência completa preservada na pasta interna work.

O pacote contém ProjectLlamaContent.framework e os serviços GRLlamaOnboarding.xpc e Grammarly Desktop Web Content.xpc. A presença desses componentes é observação de arquivos; não comprova seus papéis em execução, captura de texto ou arquitetura do corretor.

Não houve decompilação, observação de rede, inspeção de texto pessoal ou reprodução do algoritmo do Grammarly. Nenhum código ou recurso do Grammarly foi incorporado à prévia.

## Prévia

Abra previa.html. Selecione um idioma, clique nos trechos sublinhados, aplique ou ignore sugestões e use desfazer. Os cenários de app e navegador são representações na mesma página, não integrações reais.

As correções são exemplos determinísticos. Editar texto reconhece somente os padrões presentes nos exemplos. OpenCode está simulado. Nenhum texto é enviado pela prévia.

## Próxima investigação

Validar captura e substituição em campos nativos e editores ricos, posição dos sublinhados, preservação de cursor e formatação. Separadamente, medir latência e estabilidade de respostas do OpenCode. Essas capacidades permanecem não verificadas.
