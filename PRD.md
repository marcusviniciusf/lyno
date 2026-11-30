# PRD — Entrelinha

Versão: 0.5 · 26/10/2026
Status: requisitos consolidados; protótipo nativo em validação
Nome do produto: Entrelinha

## 1. Visão

Criar um assistente pessoal de escrita para macOS, com correções em inglês e português brasileiro diretamente nos campos dos aplicativos e do navegador. A experiência desejada é próxima do Grammarly: sublinhar trechos, apresentar sugestões próximas ao texto e aplicar mudanças sob controle do usuário.

Primeira versão: usar o OpenCode existente no Mac e permitir escolher o modelo. Provedores diretos por API key e modelos locais opcionais são evoluções posteriores, sem bloquear a primeira entrega.

O produto começa para uso pessoal. Existe possibilidade de abrir o código futuramente; publicação e licença permanecem indefinidas.

## 2. Problema

Corrigir texto em uma ferramenta separada exige copiar, colar e voltar ao aplicativo original. O objetivo é revisar a escrita no lugar onde ela acontece, preservando contexto, tom e fluxo de trabalho.

## 3. Usuário e contexto

- Usuário inicial: o próprio autor do projeto.
- Sistema inicial: macOS.
- Ambientes desejados: aplicativos do Mac e páginas no navegador.
- Idiomas: inglês e português brasileiro, inclusive alternância entre os dois.
- Ambientes prioritários: Aside, WhatsApp e ZapFast; aceitação individual por campo/editor.

## 4. Decisões confirmadas

- A experiência deve se aproximar do Grammarly nos apps e no navegador.
- A interação principal acontece sobre o campo real de escrita.
- O usuário poderá configurar API key e escolher provedor e modelo.
- OpenCode é a conexão do primeiro recorte; outras conexões permanecem futuras.
- Uso pessoal primeiro; possível open source depois.
- Há protótipo nativo implementado por pedidos anteriores; falta aceite no campo real. Esta revisão atualiza planejamento, sem implementar recursos, instalar dependências ou publicar.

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

Componente responsável por integração com campos e editores das páginas. Compartilha o formato de sugestões e as preferências com o aplicativo quando viável. Aside é o navegador inicial. Extensão é uma alternativa técnica condicionada às limitações demonstradas da integração nativa; não é requisito obrigatório por si só.

### Adaptadores de provedores e OpenCode

Camada comum entre as interfaces e os motores de revisão. Deve suportar provedores diretos por API key, endpoints compatíveis e OpenCode, validando respostas em um contrato único de sugestões. Investigar a interface suportada pela versão instalada do OpenCode antes de escolher CLI, serviço ou SDK. OpenCode é o primeiro adaptador; provedores diretos ficam para evolução posterior.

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

Validar primeiro o fluxo completo em campo sintético no Aside. Depois validar WhatsApp e ZapFast separadamente. Entregar sugestões inline PT/EN, melhorias, até três alternativas de reescrita, aplicar, ignorar e desfazer. Registrar cada ambiente como validado, limitado ou incompatível; não extrapolar o resultado do navegador para os apps.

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

- `/Users/marcusvinicius/Documents/projects/entrelinha/docs/archive/original-preview/previa.html`
- `/Users/marcusvinicius/Documents/projects/entrelinha/docs/archive/original-preview/inspecao.md`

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

- Provedores diretos futuros e modelo com melhor relação entre qualidade, latência e custo.
- Ativação automática ou por comando; proposta atual: automática após pausa, com opção de pausar.
- Preferência por sugestões ao clicar, passar o mouse ou ambos.
- Configuração de inglês americano/britânico e tratamento de texto misto.
- Dicionário pessoal e persistência de sugestões ignoradas.
- Necessidade de extensão após medir limites do adaptador nativo AppKit/Acessibilidade.
- Limites aceitáveis de latência e custo.
- Disponibilidade do nome Entrelinha, licença e eventual distribuição.

## 16. Ordem de execução revisada — 26/10/2026

1. Retomar ENT-022: demonstrar correção no campo real do Aside, com textos sintéticos; teste adiado pelo usuário, sem aceite até agora.
2. Completar contrato, isolamento OpenCode, descarte/cancelamento e controles de privacidade já parcialmente implementados.
3. Validar leitura, geometria, aplicação e desfazer em WhatsApp e ZapFast; documentar limites por editor.
4. Consolidar arquitetura com base nessas provas. Extensão só entra se necessária; investigar Grammarly em execução é pesquisa opcional, não bloqueio.
5. Medir qualidade PT/EN, memória, CPU/energia, latência e custo; corrigir falhas e concluir aceite ponta a ponta.
6. Evoluções posteriores: API key direta, mecanismo básico leve, modelo local opcional e possível open source.

## 17. Configuração de provedores e modelos

Requisito confirmado: o usuário poderá integrar modelos por API key e escolher qual modelo usar. OpenCode permanece como alternativa.

Proposta para validar:

- Escolher conexão: provedor direto, endpoint compatível com OpenAI ou OpenCode.
- Informar API key e selecionar modelo; permitir identificador manual quando listagem não estiver disponível.
- Testar conexão e apresentar erros de credencial, endpoint, modelo, limite e indisponibilidade.
- Guardar credenciais no Chaves do macOS, sem expor segredos às páginas, arquivos de configuração ou logs.
- A extensão solicita análise ao app por um canal autenticado, sem receber a API key.
- Mostrar o destino dos textos; não alternar provedor automaticamente sem escolha explícita.
- Usar o mesmo modelo para PT/EN inicialmente, sujeito a validação de qualidade.

Esses detalhes de armazenamento e comunicação são propostas de arquitetura; exigem prova técnica.

## 18. Backlog

Fonte de verdade: `tasks/entrelinha/tasks.json`, neste projeto. As tarefas foram criadas pelo CLI `tasks`, com dependências e critérios de aceitação. A criação do backlog não autoriza executar as tarefas de implementação.

## 19. Escopo confirmado em 24/10/2026

- Navegador prioritário: Aside (at.studio.AsideBrowser), instalado na versão 1.0.1022.1.
- Aplicativos prioritários: WhatsApp (net.whatsapp.WhatsApp), versão 26.37.76, e ZapFast (me.paolino.fastsapp), versão 0.19.0.
- Primeira versão: somente OpenCode como conexão. API key própria e provedores diretos ficam para evolução posterior; continuam no objetivo do produto.
- Ativação após pausa é hipótese a validar; limiar e custo serão medidos.
- Grammarly desligado pelo usuário para isolar os testes do Entrelinha. Investigação do Grammarly em execução fica adiada; evidência estática anterior não prova integração.
- Usar somente campos e textos sintéticos nas provas, sem enviar mensagens ou ler conversas pessoais.

Critérios da fase de viabilidade: demonstrar acesso a um campo sintético do Aside e documentar acesso, substituição e geometria nos aplicativos escolhidos; obter revisão PT/EN pelo OpenCode com permissões restritas; registrar limitações antes de consolidar arquitetura.

## 20. Configurações e idioma — 24/10/2026

Requisito confirmado: idioma configurável, seguindo o sistema por padrão. Implementado para português e inglês na interface; idioma de revisão é uma dimensão separada. Modelos devem carregar automaticamente ao abrir as configurações. Permissão deve refletir a consulta do processo atual e atualizar ao retornar dos Ajustes.

A versão 0.0.4 usa abas Geral/OpenCode/Acessibilidade. Autorização da compilação atual validada após renovar sua entrada com consentimento do usuário. Builds ad hoc futuros podem exigir nova autorização; assinatura estável permanece pendente.

## 21. Revisão real e reescrita — requisito de 24/10/2026

O usuário solicitou que a versão deixe de ser apenas configurações: corrigir campos reais, usar sublinhado mais espesso e oferecer melhorias e alternativas de reescrita próximas ao fluxo do Grammarly.

Recorte de implementação em validação: leitura somente do campo editável ativo nos apps autorizados, pausa antes de analisar, limite inicial de 4.000 unidades UTF-16, correções em vermelho e melhorias em laranja com traço de 3 pontos, painel com aplicar/ignorar e até três reescritas (clara, concisa e profissional). Todas as alterações exigem escolha do usuário.

Revisão automática tem ativação explícita e começa pausada a cada abertura. O texto é enviado ao modelo selecionado no OpenCode; provedor pode ser remoto. A sessão de revisão é própria, isolada em diretório de suporte do Entrelinha, com ferramentas negadas e tentativa de interrupção/remoção após terminar. Falhas de remoção podem deixar a sessão no OpenCode; não prometer ausência total de retenção do serviço.

A aplicação verifica versão e trecho original antes de substituir. Substituição usa texto selecionado ou colagem no editor de destino, sem pressionar Enter. Desfazer e preservação de formato precisam ser aceitos por editor; WhatsApp e ZapFast não serão declarados validados a partir de teste no Aside.

A implementação desta seção está autorizada pelo pedido atual do usuário. Build compilado e backend testado não equivalem a aceitação inline: registrar teste real separadamente.

## 22. Leveza e modelo local opcional — decisão de 24/10/2026

Prioridade confirmada: manter o Entrelinha leve. O primeiro recorte continua usando somente OpenCode; nenhum modelo de linguagem será embarcado ou baixado obrigatoriamente. OpenCode instalado localmente não significa inferência offline: o destino depende do modelo/provedor escolhido.

### Evolução posterior

- Avaliar correções básicas por mecanismo leve, separado da IA generativa; ainda não implementado nem validado em PT/EN.
- Oferecer modelo local como download opcional, gerenciado pelo Entrelinha, após estudo de viabilidade.
- Mostrar tamanho do download, espaço necessário, idiomas, requisitos e consumo de memória medido; tamanho em disco não representa RAM em execução.
- Permitir escolher explicitamente Local ou OpenCode. Nunca trocar para nuvem automaticamente quando o modo local falhar.
- No modo local, executar a revisão sem internet após o download, sem API key e sem envio do texto a serviços externos.
- Carregar o modelo sob demanda e liberar sua memória após inatividade; oferecer remoção dos arquivos baixados.
- Avaliar melhorias e reescritas sob comando do usuário para reduzir trabalho contínuo. Não alterar agora o comportamento automático existente.

Qwen3.5 4B quantizado e llama.cpp são candidatos para prova, não escolhas aprovadas. Comparar alternativas menores antes de definir modelo ou runtime. Verificar licença e possibilidade de distribuição antes de incorporar arquivos ao produto.

### Condições para adotar

Medir RAM em repouso, carregamento, pico e após descarregar; CPU/GPU, energia, latência inicial e com modelo carregado. Comparar qualidade PT/EN, falsos positivos e preservação de significado com a referência via OpenCode. Definir limites numéricos e hardware mínimo com base nas medições, antes de promover o modo local como utilizável. Não prometer equivalência ao Grammarly nem ausência de impacto na bateria.

Referências de produto: [Grammarly descreve análise na nuvem](https://www.grammarly.com/blog/product/how-does-grammarly-work/); [Superwhisper oferece modelos locais e remotos](https://superwhisper.com/models). Essas referências não estabelecem todos os componentes internos desses aplicativos.

Estado: planejamento futuro. Este registro não instala runtimes, baixa modelos ou altera a integração atual. O teste inline no Aside foi adiado pelo usuário; ENT-022 continua sem aceite ponta a ponta.

## 23. Objetivo e definição de entrega — revisão de 26/10/2026

O objetivo é escrever melhor dentro do aplicativo em uso, sem copiar e colar para um editor separado. O produto pessoal deve aparecer na barra de menus e oferecer correções PT/EN, sublinhados visíveis de 3 pontos, explicações curtas, melhorias e reescritas opcionais. Interface segue o idioma do sistema, com escolha PT/EN; idioma da interface não força o idioma do texto.

A entrega inicial exige: configurações OpenCode com modelo listado/manual e falhas reais; Acessibilidade com estado correto; revisão habilitada explicitamente; pausa e bloqueio por ambiente; exclusão de senhas antes da leitura; nenhuma alteração sem escolha do usuário; descarte de resultados antigos; aplicação segura e desfazer nos campos aceitos. Correção automática significa analisar após pausa, não aplicar alterações automaticamente. Campos incompatíveis precisam ser identificados.

Leveza é critério de aceitação: não bloquear digitação, não chamar o modelo por tecla, limitar contexto/concorrência e medir consumo do app e dos processos de revisão. Limites quantitativos ainda precisam ser definidos com evidência. Nenhum modelo grande será obrigatório. Reescrita sob comando e mecanismo básico sem LLM são hipóteses futuras, não mudanças aprovadas no comportamento atual.

Estado consolidado: existe código AppKit, menu, configurações, contrato e integração OpenCode, além de overlay/painel implementados. Há evidência de build e resposta real do motor; não há aceite ponta a ponta do overlay, aplicação e desfazer no Aside, WhatsApp ou ZapFast. Concluir uma tarefa exige evidência correspondente, não apenas código existente. O pedido atual autoriza revisar documentos/backlog, não executar as evoluções.

## 24. Direção visual confirmada — 27/10/2026

A referência enviada exige painel flutuante contextual junto ao trecho, em vez de painel lateral. Mostrar original e correção, aceitação rápida e acesso a melhorar/reescrever. A prévia demonstra essa direção; ENT-022/ENT-013 devem incorporar e validar no campo real. Tradução da referência não entra automaticamente no escopo.
