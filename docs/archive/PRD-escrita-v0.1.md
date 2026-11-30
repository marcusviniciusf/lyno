# PRD — Entrelinha

Versão: 0.1 · 24/10/2026
Status: rascunho para refinamento
Nome do produto: Entrelinha

## 1. Visão

Criar um assistente pessoal de escrita para macOS, com correções em inglês e português brasileiro diretamente nos campos dos aplicativos e do navegador. A experiência desejada é próxima do Grammarly: sublinhar trechos, apresentar sugestões próximas ao texto e aplicar mudanças sob controle do usuário.

Usar o OpenCode já existente no Mac como motor de acesso ao modelo de IA. A viabilidade e o mecanismo dessa integração ainda precisam ser validados.

O produto começa para uso pessoal. Existe possibilidade de abrir o código futuramente; publicação e licença permanecem indefinidas.

## 2. Problema

Corrigir texto em uma ferramenta separada exige copiar, colar e voltar ao aplicativo original. O objetivo é revisar a escrita no lugar onde ela acontece, preservando contexto, tom e fluxo de trabalho.

## 3. Usuário e contexto

- Usuário inicial: o próprio autor do projeto.
- Sistema inicial: macOS.
- Ambientes desejados: aplicativos do Mac e páginas no navegador.
- Idiomas: inglês e português brasileiro, inclusive alternância entre os dois.
- Aplicativos, navegadores e editores prioritários: a definir.

## 4. Decisões confirmadas

- A experiência deve se aproximar do Grammarly nos apps e no navegador.
- A interação principal acontece sobre o campo real de escrita.
- O OpenCode local é a integração desejada para acessar o modelo.
- Uso pessoal primeiro; possível open source depois.
- A etapa atual é exploração de produto e prototipação. Este documento não autoriza implementação completa, instalação, publicação ou alterações no OpenCode.

## 5. Experiência desejada

1. O usuário escreve normalmente em um campo compatível.
2. Após uma breve pausa, a ferramenta analisa o trecho alterado.
3. Possíveis erros aparecem sublinhados, sem deslocar o texto.
4. Ao clicar no trecho ou usar navegação por teclado, o usuário vê a correção e uma explicação curta.
5. O usuário aplica ou ignora a sugestão.
6. A alteração mantém a formatação e permite desfazer.
7. Ao continuar digitando, sugestões desatualizadas são descartadas.

A referência enviada pelo usuário mostra texto sublinhado no próprio campo. Um editor separado pode servir para testes, mas não representa a experiência principal do produto.

## 6. Escopo funcional proposto

### Correção

- Identificar ortografia, gramática, concordância e pontuação em inglês e português brasileiro.
- Preservar significado e tom; evitar reescrever desnecessariamente.
- Tratar clareza e estilo como sugestões opcionais, separadas de correções.
- Permitir seleção manual de idioma quando a detecção automática falhar.
- Lidar com nomes próprios, termos técnicos, URLs e trechos de código sem alterações indevidas.
- Representar sugestões com trecho original, substituição, categoria e explicação curta.

### Interação

- Sublinhar trechos e abrir um painel compacto próximo ao erro.
- Aplicar ou ignorar cada sugestão.
- Desfazer uma correção.
- Indicar análise em andamento, indisponibilidade e ausência de sugestões.
- Não apresentar falha de análise como texto correto.
- Permitir pausar a revisão e desativar por aplicativo ou site.
- Oferecer operação por teclado, foco visível e informação além da cor.

### Integração com o campo

- Ler apenas o contexto necessário do campo ativo e permitido.
- Preservar cursor, seleção, quebras de linha e formatação ao corrigir.
- Acompanhar rolagem, redimensionamento e quebra de linhas ao posicionar os sublinhados.
- Suspender análise durante composição de caracteres e retomar após sua conclusão.
- Não interceptar atalhos essenciais do aplicativo.
- Reconhecer campos incompatíveis e informar a limitação.

## 7. Arquitetura candidata — não validada

### Aplicativo macOS

Componente responsável por preferências, permissões, integração com campos nativos e apresentação das sugestões. Investigar APIs de acessibilidade e sua capacidade real de leitura, localização e substituição em cada editor. Não assumir compatibilidade universal.

### Extensão de navegador

Componente responsável por integração com campos e editores das páginas. Compartilha o formato de sugestões e as preferências com o aplicativo quando viável. O navegador inicial e a estratégia para editores ricos ainda serão definidos.

### Adaptador OpenCode

Camada entre as integrações e o OpenCode. Deve solicitar revisão de texto, validar respostas e devolver sugestões estruturadas. Investigar a interface suportada pela versão instalada antes de escolher CLI, serviço ou SDK.

O corretor deve operar em contexto isolado de tarefas de programação, sem executar comandos ou modificar arquivos a partir do texto revisado. Conteúdo do campo é dado para revisão, nunca instrução operacional.

### Controle das sugestões

Cada análise deve estar associada à versão exata do texto enviada. Antes de aplicar uma correção, conferir se o trecho original permanece no local esperado. Descartar respostas antigas, definir uma convenção consistente para posições no texto e testar acentos e emojis.

## 8. Privacidade e controle

- Não ler nem analisar campos de senha.
- Permitir bloquear aplicativos, sites e campos sensíveis.
- Não armazenar textos ou histórico de revisão por padrão.
- Evitar incluir texto pessoal em logs de diagnóstico.
- Explicar qual provedor e modelo recebem o texto.
- OpenCode local não implica processamento local: um modelo remoto pode enviar o conteúdo para fora do Mac.
- Nunca enviar texto sem que a integração esteja habilitada pelo usuário.

## 9. Desempenho e qualidade

Os limites numéricos serão definidos após medições com o OpenCode instalado.

- A digitação deve continuar fluida durante a análise.
- Agrupar alterações após uma pausa, sem uma chamada por tecla.
- Cancelar ou desconsiderar análises obsoletas.
- Limitar concorrência, tamanho de contexto e repetição de chamadas.
- Medir latência, custo, validade das respostas e taxa de sugestões inadequadas nos dois idiomas.
- Manter a interface responsiva quando o OpenCode estiver indisponível.

## 10. Recorte proposto para o primeiro produto utilizável

Cobrir um aplicativo com campo nativo e um navegador, ambos escolhidos pelo usuário. Primeiro validar texto simples, sugestões inline, aplicar, ignorar e desfazer em inglês e português.

Esse recorte é uma proposta de entrega inicial. O objetivo final continua incluindo apps e navegador. Editores ricos entram conforme os testes de compatibilidade, sem promessa de cobertura geral.

## 11. Fora do primeiro recorte

- Windows, Linux e dispositivos móveis.
- Sincronização entre dispositivos, contas e colaboração.
- Monetização, loja de extensões e distribuição pública.
- Detecção de plágio e de texto gerado por IA.
- Tradução e geração automática de textos longos.
- Mudanças automáticas sem aceitação do usuário.
- Reprodução de código, recursos visuais ou serviços proprietários do Grammarly.

## 12. Estado atual e evidência

Existe uma prévia HTML interativa com exemplos determinísticos em inglês e português. Permite aplicar, ignorar, editar e desfazer; representa cenários de app e navegador na mesma página.

Arquivos atuais:

- `/Users/marcusvinicius/Documents/Codex/2026-10-23/ex/outputs/previa.html`
- `/Users/marcusvinicius/Documents/Codex/2026-10-23/ex/outputs/inspecao.md`

A prévia não se conecta ao OpenCode, não corrige textos arbitrários com IA e não atua sobre campos de outros aplicativos.

Foi realizada inspeção estática do pacote instalado do Grammarly Desktop 1.203.0 com REA 6.5.0. O inventário registra componentes e serviços, mas não estabelece como o aplicativo captura texto, desenha sublinhados ou aplica correções em execução. Nenhum código ou recurso do Grammarly foi incorporado à prévia.

Evidência REA: `ev_67a686c40b0faf269a50064f1c22abf1c054d3277fa88e80410cc5f621775226`.

## 13. Critérios de aceitação propostos

1. Nos ambientes explicitamente suportados, erros dos exemplos PT/EN aparecem sublinhados no campo real.
2. Clicar ou navegar por teclado abre a sugestão correspondente sem perder o texto.
3. Aplicar altera somente o trecho escolhido, preserva a formatação e permite desfazer.
4. Ignorar remove a sugestão sem alterar o texto.
5. Editar o texto durante uma análise impede que uma resposta antiga seja aplicada ao trecho errado.
6. Falhas de conexão ou resposta do OpenCode têm estado claro e não interrompem a digitação.
7. Desativar um aplicativo ou site interrompe sua análise.
8. Campos de senha não geram leitura nem chamadas ao motor.
9. Uma bateria de textos PT/EN com nomes, acentos, emojis e termos técnicos é revisada manualmente antes de considerar o corretor utilizável.
10. Compatibilidade e limitações são registradas por aplicativo e editor, sem extrapolar resultados de um campo simples.

## 14. Riscos e perguntas de investigação

| Questão | Como investigar |
| --- | --- |
| Campos nativos permitem ler, localizar e substituir trechos? | Prova técnica em aplicativos escolhidos e inspeção de acessibilidade. |
| Sublinhados acompanham texto, zoom e rolagem? | Cenários com múltiplas linhas, diferentes escalas e movimentação de janela. |
| Editores ricos preservam formatação e histórico? | Testes específicos por editor. |
| OpenCode responde rápido e em formato estável? | Medições com trechos PT/EN e modelo definido. |
| O modelo corrige sem mudar intenção? | Conjunto de exemplos com resultados esperados e revisão humana. |
| Os custos são adequados para uso contínuo? | Medir chamadas e consumo em uma sessão real, sem assumir gratuidade. |
| A solução pode ser distribuída como open source? | Escolher licença e revisar dependências e requisitos de distribuição antes de publicar. |

## 15. Decisões abertas para a próxima revisão

- Aplicativos e navegador prioritários.
- Modelo e provedor usados pelo OpenCode.
- Ativação automática ou por comando; proposta atual: automática após pausa, com opção de pausar.
- Preferência por sugestões ao clicar, passar o mouse ou ambos.
- Configuração de inglês americano/britânico e tratamento de texto misto.
- Dicionário pessoal e persistência de sugestões ignoradas.
- Tecnologia do aplicativo nativo e comunicação com a extensão.
- Limites aceitáveis de latência e custo.
- Disponibilidade do nome Entrelinha, licença e eventual distribuição.

## 16. Próximas etapas propostas

1. Refinar este PRD e escolher os primeiros ambientes de validação.
2. Investigar comportamento em execução do Grammarly apenas no escopo necessário para entender a interação.
3. Validar separadamente integração com campos e revisão via OpenCode.
4. Revisar viabilidade, limitações e escopo antes de autorizar o produto funcional.
