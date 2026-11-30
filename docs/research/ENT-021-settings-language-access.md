# ENT-021 — configurações, idioma e autorização

24/10/2026. Versão local 0.0.4.

## Implementado

- Janela única de configurações com abas nativas Geral, OpenCode e Acessibilidade. Abrir Entrelinha e Configurações levam à mesma janela, eliminando o diagnóstico antigo separado.
- Modelos carregados automaticamente na primeira abertura por processo e ao mudar o caminho; atualização manual disponível. Seleção existente preservada. Sem consulta duplicada ao apenas reabrir a mesma janela.
- Idioma de interface: seguir sistema por padrão, português e inglês como opções explícitas. Troca atualiza janela, abas, mensagens e menus sem reiniciar. Preferência persistida; IDs de modelo e idiomas de revisão não são alterados.
- Acessibilidade consultada no processo atual a cada dois segundos e na ativação do app; notificação atualiza janela e menu. Não exibe autorização apenas porque uma entrada existe nos Ajustes.
- Link direto aos Ajustes, caminho do bundle atual e orientação para autorização de builds antigos. Nenhuma permissão é concedida pelo timer ou ao abrir a janela.

## Causa e recuperação da permissão

Assinatura ad hoc inspecionada: requisito designado baseado em cdhash. Não havia identidade de assinatura válida instalada. Uma nova compilação muda essa identidade. Também havia um EntrelinhaProbe antigo em execução com o mesmo bundle ID; ele foi encerrado pela interface.

Usuário autorizou explicitamente remover a entrada antiga e adicionar o app atual. Em Ajustes, selecionou-se somente Entrelinha, removeu-se a entrada e adicionou-se o caminho exato work/Entrelinha.app. O próprio app passou automaticamente de Access not yet recognized para Access granted. Depois de sair e abrir novamente, continuou autorizado. Nenhuma permissão de outro app foi alterada; não se usou tccutil reset nem alteração direta do banco TCC.

Limite: a assinatura de desenvolvimento segue ad hoc. Compilações futuras com bytes diferentes podem precisar de nova autorização; polling corrige estado defasado, não ignora o controle de assinatura do macOS. Assinatura estável de desenvolvimento é trabalho futuro, sem criar certificados ou modificar o Chaves neste passo.

## Validação

- Swift compilou e assinatura local foi verificada.
- UI inspecionada visualmente nas abas Geral, OpenCode e Acessibilidade, em inglês e português.
- 38 modelos reais carregados ao abrir sem clique em Atualizar.
- Sistema inglês selecionou English automaticamente; override Português atualizou interface e menus; restaurou-se Follow system e verificou-se persistência após reinício.
- Sete casos puros de resolução de idioma: prioridade de idioma do sistema, override, fallback para inglês e lista vazia. Executável de teste em work/language-tests/run.
- Estado próprio do app: accessibilityTrusted=true, languagePreference=system, interfaceLanguage=en e statusItemVisible=true após reinício.
- O corretor inline e credenciais diretas continuam fora da implementação desta tarefa.
