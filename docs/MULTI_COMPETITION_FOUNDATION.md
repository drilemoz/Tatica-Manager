# Fundação multi-competição

## Objetivo

Permitir que uma carreira possua várias competições simultâneas sem duplicar clubes, atletas, contratos, CPU ou Match Engine. A fundação serve primeiro à futura Série B e aos estaduais, mas não contém IDs ou regras específicas que obriguem o modelo a ser brasileiro.

## Estado do mundo e estado da competição

`CareerState` continua sendo o mundo da carreira: clubes carregados, jogadores, técnicos, mercado, contratos, finanças, data e calendário global.

`CompetitionSeasonState` contém somente o que precisa ser independente por torneio:

- `competitionId`;
- participantes;
- progresso/rodada;
- classificação;
- estatísticas de jogadores;
- disciplina/suspensões;
- fases/grupos;
- conclusão.

O mesmo `Club` e o mesmo `Player` são referenciados por ID em várias competições. Não há cópia de elenco para estadual, liga ou copa.

## Calendário global

Os fixtures de todos os torneios permanecem em `CareerState.fixtures`. Cada fixture possui `competitionId` e pode possuir `stageId`, `groupId`, `tieId` e `leg`.

Essa decisão permite detectar conflitos quando um mesmo clube participa de mais de um torneio. `CompetitionCalendarEngine` concilia as datas carregadas antes que o calendário seja usado pela carreira. Regras específicas de cada campeonato devem continuar no seu gerador/regulamento, não na UI e não no Match Engine.

## Formatos

`CompetitionFormat` diferencia liga em dois turnos, liga em turno único, mata-mata, grupos + mata-mata e jogo único. Somente formatos de liga possuem geração automática nesta release. Formatos de copa são representáveis no domínio, mas o sistema lança erro explícito se alguém tentar ativá-los antes de existir o regulamento real.

Isso é intencional: Copa do Brasil, Libertadores, estaduais e Mundial não devem receber um gerador fictício genérico que produza regulamentos incorretos.

## Catálogo doméstico e internacional

Competições domésticas continuam organizadas em `CompetitionCatalog.countries`. `CompetitionCatalog.internationalCompetitions` é uma coleção separada para torneios supranacionais. Ela fica vazia enquanto não houver dados reais.

Assim, no futuro, Libertadores/Sul-Americana/Mundial não precisarão ser cadastradas como se pertencessem ao Brasil. `CompetitionCatalog.allCompetitions` é a visão única usada pela configuração do save.

## Match Engine

`MatchEngine.simulate` já possui o isolamento desejado: recebe uma partida e devolve `MatchResult`. Ele não deve receber `CareerState`, não atualiza classificação e não persiste save.

`MatchCareerImpactEngine` aplica o resultado ao mundo da carreira. Efeitos físicos permanecem no jogador global; estatísticas e disciplina competitivas são gravadas no `CompetitionSeasonState` correto.

`CompetitionSimulationEngine` escolhe quando jogos CPU devem ser resolvidos. O custo da resolução continua vindo de `CareerLeagueSetup`: `full` usa o Match Engine; `background` pode usar o resolvedor estatístico leve.

## Compatibilidade

O schema 13 preserva os campos legados `standings` e `roundIndex` como espelho da `primaryCompetitionId`. Isso evita uma migração abrupta de todas as telas e mantém compatibilidade de leitura.

Saves schema 12 que ainda tinham apenas uma classificação são promovidos para um `CompetitionSeasonState` da competição principal. IDs históricos da Série A não são alterados.

Migrações de identidade também percorrem participantes e tabelas persistidas dentro das fases/grupos.

## Limites intencionais antes de injetar novos torneios

A Série B está cadastrada desde 0.1.1.178 e habilitada desde 0.1.1.179. Para ativar estaduais/copas, ainda será necessário cadastrar seus participantes e implementar os regulamentos/calendários específicos. Promoção/rebaixamento, classificação continental e critérios próprios de desempate devem ser engines/regras da competição, não condicionais espalhados pelo `GameController`.

Alterar uma competição de `unloaded` para carregada no meio da temporada continua bloqueado, porque exigiria reconstruir retrospectivamente calendário e resultados. A seleção permanece definida no início da carreira.
## Correção de conclusão da temporada — 0.1.1.78

A conclusão da temporada é derivada dos fixtures das competições carregadas, e não exclusivamente do campo persistido `CompetitionSeasonState.completed`. Isso preserva compatibilidade com fluxos/saves legados que podem atualizar os jogos antes de reconstruir o estado competitivo. Quando uma competição carregada não possui fixtures persistidos, o flag continua sendo usado como fallback explícito.


## Série B — fundação do banco e regulamento (0.1.1.178)

- Catálogo brasileiro com 40 IDs permanentes: Série A 001–020, Série B 021–040. Dados padrão fictícios, 24 jogadores por clube e 40 técnicos fictícios. O gerador da B usa uma semente separada para preservar os IDs originais da A e dos jogadores livres.
- `LeagueDivisionRules` descreve nível, destinos de acesso/rebaixamento e confrontos de playoff de forma independente dos participantes. Para 2026: dois acessos diretos, 3º x 6º e 4º x 5º em ida e volta, quatro rebaixamentos. Fonte: https://www.cbf.com.br/futebol-brasileiro/noticias/competicoes-ranking/a/brasileirao-serie-b-comeca-com-novo-formato (20/03/2026).
- Editor padrão navega entre divisões, importa a Série A, os nomes da B ou ambas. O pacote B contém somente nomes/siglas de clubes da temporada inicial de 2026; jogadores, técnicos, estádios e atributos permanecem fictícios ou personalizados. Não há escudos oficiais novos. Importação parcial aceita somente uma divisão completa e preserva a outra, os técnicos não substituídos e os jogadores livres. Importação conjunta mantém os elencos e livres já distribuídos na A.
- `upgradeStoredDefaultPack` amplia bancos padrão antigos de 20 para 40 clubes, preservando dados personalizados e resolvendo colisões de nomes/siglas nos novos clubes. Saves existentes não são expandidos nem migram de schema.
- A Série B aparece no seletor de ligas como **em preparação**; `activationPendingReason` bloqueia sua ativação esportiva até o motor de playoffs e movimentação entre divisões estar pronto. A Série A segue jogável nos mesmos presets. Não houve mudança no Match Engine, regras financeiras/transferências, SDK, workflow ou assinatura.
- Próxima entrega 0.1.1.179 (versionCode 180): calendário completo da B, seleção de clube jogável, motor de playoffs, troca de participantes entre A e B, comportamento explícito enquanto Série C não existir, testes de temporada e revisão das referências à divisão original. Finanças e metas específicas por divisão continuam para etapa seguinte; não ativar se impedirem uma carreira consistente.
- Validação desta entrega: testes Dart de fundação adicionados, versão e estrutura dos dados verificadas localmente; Flutter/Dart não disponíveis neste ambiente. Análise estática, suíte de testes e APK dependem do CI. Nenhum log de erro novo foi anexado.

## Série C — fundação (0.1.1.182)

- Catálogo nacional com 60 clubes: A 001–020, B 021–040, C 041–060. São 1.440 atletas de clubes (24 por clube), 28 livres no padrão e 60 técnicos fictícios. Semente da C independente mantém geração anterior. Bancos padrão completos de 20 ou 40 clubes são ampliados preservando personalizações; carreiras existentes não são expandidas.
- Importação opcional `assets/data/brasileirao_serie_c_2026.tmpack` contém somente nomes e siglas, sem escudos ou elencos oficiais. Editor permite A, B, C, A+B ou todas; a união de divisões completas é validada globalmente e preserva divisões não selecionadas.
- Regulamento de referência CBF 2026: 20 clubes, turno único de 19 rodadas, grupos de acesso com posições [1,4,5,8] e [2,3,6,7], seis rodadas em cada grupo, dois acessos por grupo e final de ida e volta entre líderes; dois descensos previstos. São 216 partidas (190+24+2). Fonte: https://www.cbf.com.br/futebol-brasileiro/noticias/jogosdehoje-copa-brasil/a/cbf-realiza-conselho-tecnico-da-serie-c-de-2026 e https://stcbfsiteprdimgbrs.blob.core.windows.net/img-site/cdn/REC_Brasileiro_Serie_C_2026_f894bdfed3.pdf (Anexos A/B).
- `PromotionGroupRules` e `openingLeagueFormat` apenas descrevem o formato. `plannedParticipantCounts` registra 24 clubes em 2027 e 28 em 2028, sem executar expansão. Não foi implementada mudança de regulamento por ano nem entrada de clubes da D. A C permanece bloqueada no planejador e gerador, portanto A/B seguem com 40 clubes jogáveis e sem descenso efetivo da B. Finanças da C e critérios oficiais de desempate ainda pendentes.
- Validação local: metadados, ícones, dados JSON/IDs e integridade ZIP. Testes Dart acrescentados e ajustados, não executados por falta de Flutter/Dart. Sem logs novos do CI. Próxima 0.1.1.183 (versionCode 184): motor de turno único, quadrangulares e final, acesso B/C e carregamento transitivo das divisões; decidir transição plurianual sem excluir clubes. Não ativar antes de garantir virada de temporada consistente.

## Histórico: Série B — estabilidade e auditoria (0.1.1.181)

- Desempate por confronto direto considera somente a fase regular. Resultados dos playoffs não alteram a ordem da tabela nem os participantes usados no acesso. A abertura pelo SQLite recalcula as classificações derivadas de saves com playoffs, sem modificar resultados, contratos ou schema.
- A geração dos playoffs é idempotente e recupera pernas futuras ausentes pelos IDs originais, sem inventar resultados históricos. O vencedor exige uma ida e uma volta com mandos corretos. A fase conta rodadas completas, não partidas individuais; a classificação mostra os acessos confirmados dos playoffs.
- Indexação de clubes e fixtures na simulação CPU, agrupamento de jogos por rodada na reconstrução de estado e geração do segundo turno sem varredura repetida. Sem benchmark de tempo ou memória. O modo segundo plano continua usando o MatchEngine completo para preservar eventos, cartões e estatísticas, sem apresentação Flame.
- Disciplina continua compartilhada entre fase regular e playoffs da mesma liga e isolada das demais. Mantida a regra disciplinar simulada existente; critérios oficiais adicionais (cartões/sorteio) e eventual zeragem específica de fase não foram implementados. Não houve alteração na economia, pacotes de nomes, workflow, SDK ou schema.
- Testes Dart adicionados para classificação, recuperação futura de fixtures, validação de mandos, disciplina e duas viradas consecutivas com placares sintéticos. Não equivalem a simulação completa nem benchmark. Sem Flutter/Dart neste ambiente; análise estática, testes e APK pendentes no CI. Saves com resultados históricos faltando não são reparados automaticamente. Série C permanece desativada, sem descenso efetivo da B. Próxima proposta: 0.1.1.182 (versionCode 183), fundação da Série C após confirmação do CI.

## Histórico: Série B — integração administrativa (0.1.1.180)

- `LeagueEconomyRules` no catálogo define valores simulados de TV, premiação, novos contratos comerciais e percentuais do orçamento. Série A conserva os valores de TV, premiação e patrocínio. Série B: TV R$ 100–200 mil por rodada (torcida e posição), prêmio R$ 500 mil–3 milhões pela tabela regular e novos patrocínios a 45% do valor de referência da A. São parâmetros de equilíbrio, não dados oficiais.
- A premiação fecha cada liga carregada uma vez na transição de temporada, após as partidas exigidas, sem somar playoffs à classificação. Jogos extras mantêm a receita de estádio sem duplicar cotas regulares. Contratos comerciais ativos não são reprecificados ao mudar de divisão; novos contratos e propostas usam a divisão atual.
- No início da carreira e na virada anual, limite inicial de transferências da B é de 35% do caixa livre mais reservas já assumidas, sem aumentar autorizações ou alterar saldos. O orçamento departamental prioriza folha (45% do restante), estádio 14%, base 15%, estrutura 10% e operações o restante. A diretoria pode redistribuir os limites pelo painel existente. Os demais controles de caixa continuam válidos.
- Metas da B derivadas de reputação relativa: acesso direto para os dois favoritos, playoffs para os quatro seguintes, posições intermediárias ou top 16 para os demais. A Série C ainda não está ativa; não há descenso da B. Não se alteram contratos dos jogadores, elencos nem saves antigos automaticamente. Campo opcional de rótulo da meta mantém leitura dos saves anteriores.
- Validação: metadados, ícones e ZIP via verificadores locais; testes Dart de regressão incluídos, mas não executados sem SDK. Próxima 0.1.1.181 (versionCode 182): estabilidade, desempenho, disciplina e auditoria de carreiras longas; verificar logs do CI e economia de vários anos antes da Série C.

## Histórico: Série B — integração esportiva (0.1.1.179)

- Novas carreiras criadas pela interface carregam ambas as divisões; modo rápido mantém a outra em segundo plano. A seleção de clubes oferece as duas séries. A API legada de criação sem configuração explícita da Série A mantém o mundo original de 20 clubes, para compatibilidade; saves antigos não recebem clubes adicionais automaticamente.
- Calendário simulado: Série B inicia em 21 de março, com 38 rodadas e quatro partidas de playoff após a fase regular. O motor usa os IDs persistidos, não os participantes originais. Os playoffs 3º x 6º e 4º x 5º têm volta na casa do melhor colocado; empate agregado favorece a melhor campanha. Fonte: https://www.cbf.com.br/futebol-brasileiro/noticias/competicoes-ranking/a/brasileirao-serie-b-comeca-com-novo-formato e https://www.uol.com.br/esporte/futebol/ultimas-noticias/2026/11/20/playoffs-serie-b-criterios-desempate.amp.htm. Datas fictícias, não reprodução da tabela oficial.
- Os playoffs não alteram a classificação regular. Quatro acessos e quatro descensos entre A e B na virada; os quatro últimos da B permanecem temporariamente enquanto C não estiver carregada. Divisão do usuário acompanha a nova composição e a liga atual fica completa. Jogos extras usam contabilidade de partidas adicionais; não geram rodada extra de mercado.
- Finanças específicas da B, premiação, critérios adicionais de desempate da fase regular, disciplina específica dos playoffs, balanceamento, revisão de todas as telas e torneios seguintes permanecem pendentes. A B usa as regras financeiras regulares existentes, sem premiação anual específica nesta versão. Sem mudança de schema ou workflow.
- Validação: verificadores Python de metadados, ícones e integridade ZIP; testes Dart adicionados, sem execução Flutter/Dart ou APK neste ambiente. Próxima 0.1.1.180, versionCode 181: integração administrativa e financeira, auditoria da disciplina e validação de CI.


## Série C — regulamento e estabilidade (0.1.1.185)

- REC CBF 2026, arts. 16, 20–22, 25–26 e 40: https://stcbfsiteprdimgbrs.blob.core.windows.net/img-site/cdn/REC_Brasileiro_Serie_C_2026_f894bdfed3.pdf . Primeira fase: pontos, vitórias, saldo, gols, vermelhos, amarelos e sorteio reproduzível. Quadrangulares: confronto direto pelo agregado apenas entre dois clubes empatados nos critérios anteriores, antes dos cartões. Mando da final: pontos, vitórias, saldo e sorteio; classificação combinada dos eliminados inclui cartões.
- Resultados novos da C, tanto ao vivo quanto CPU, persistem estatísticas de cartões por fixture; o placar da disputa de pênaltis é opcional e separado dos gols regulamentares. Disputa automática com cinco cobranças por lado, encerramento antecipado e alternadas se necessário; chance fictícia de 76% por cobrança, sem participação manual ou animação. Campos JSON opcionais, schema SQLite inalterado. Fixtures históricos sem cartões conservam o desempate legado na fase afetada; final antiga empatada sem pênaltis mantém seu vencedor legado, sem inventar placar.
- Ao gerar quadrangulares pela primeira vez, zera os amarelos acumulados, preservando suspensões, vermelhos e estatísticas; não repete ao recuperar uma partida. Recuperação de partidas futuras dos grupos e final pelos IDs, mandos e datas originais quando há âncora compatível; não recupera resultados históricos. Validação adicional de pares e participantes dos grupos.
- Testes Dart novos: cartões, confronto direto, serialização antiga/nova, disciplina, recuperação futura, pênaltis e idempotência. Testes de múltiplas temporadas existentes preservados. Não há SDK Dart/Flutter no ambiente; execução de testes, análise, APK, simulação financeira longitudinal e benchmark continuam pendentes. Sem novos logs anexados. Não há alteração dos parâmetros financeiros de 184, da identidade de clubes, dos pacotes ou do workflow.
- Próxima 0.1.1.186 (versionCode 187): fundação modular da Série D, depois integração do acesso e expansão da C conforme regulamentos por temporada, condicionada à validação do CI. Mantém 20 clubes na C até existir uma divisão inferior carregada. Calendário oficial exato, regras de inscrição, disciplina histórica incompleta e pênaltis interativos ainda não implementados.

## Série C — administração e economia (0.1.1.184)

- Premiação anual pela classificação definitiva: campeão/vice, demais promovidos, eliminados nos grupos e demais da fase inicial. Campanha combinada usa pontos, vitórias, saldo e gols; desempate residual por ID, ainda sem cartões/sorteio oficial. A e B mantêm premiação regular.
- Valores fictícios: prêmio final R$ 250 mil–1,5 milhão, mais R$ 250 mil por quadrangulares, R$ 350 mil por acesso, R$ 200 mil por final e R$ 300 mil por título, cumulativos no fechamento anual. TV adicional R$ 75 mil por partida de grupo e R$ 125 mil por partida final, por clube, sem repetir patrocínio regular. TV regular e patrocínio de 25% da referência A preservados. Salário dos atletas gerados inicialmente na C a 75% da referência do gerador (piso R$ 2 mil); contratos importados e saves preservados. Não é garantia de solvência; falta simulação financeira longitudinal.
- Histórico compacto por competição/temporada com IDs permanentes, classificação e promovidos, salvo no JSON da carreira, sem alteração de schema SQL; campo ausente em saves antigos vira lista vazia. Usado como marcador de liquidação atômica de prêmios para todos os clubes, inclusive CPU. Classificação final e últimos cinco registros visíveis na tela de classificação. Sem inventar resultados de temporadas antigas. Histórico pessoal do técnico continua com a tabela regular.
- Diretoria diferencia metas de acesso, quadrangulares, classificação intermediária e evitar a zona de descenso; avaliação considera grupos e classificação final. Regulamento da CBF consultado: https://stcbfsiteprdimgbrs.blob.core.windows.net/img-site/cdn/REC_Brasileiro_Serie_C_2026_f894bdfed3.pdf (arts. 15–26, 27–30); expansão: https://www.cbf.com.br/futebol-brasileiro/noticias/campeonato-brasileiro-serie-c/a/titulo-do-maringa-encerra-ultima-serie-c-com-20-clubes e https://www.cbf.com.br/a-cbf/por-dentro-da-cbf/comissao-dopagem/autorizacao-de-uso-terapeutico/cbf-anuncia-novo-calendario-do-futebol-profissional-masculino. Projeções por ano de saída: 2026/27 seis acessos da D e dois descensos da C; 2028 seis de cada. Apenas metadados, sem ativar D ou alterar membros das carreiras atuais.
- Pendentes: desempates oficiais incluindo cartões, disciplina entre fases, disputa de pênaltis registrada/jogável, recuperação de fixtures ausentes, expansão efetiva e formato de 2028, desempenho e balanceamento comprovados em várias temporadas. Não recebemos logs de CI nesta entrega. Testes Dart novos de cotas, premiação, histórico, compatibilidade e duas viradas sintéticas; execução Dart/Flutter/APK pendente por ausência do SDK. Validação local de metadados, ícones e integridade ZIP. Próxima 0.1.1.185 (versionCode 186): concluir pendências esportivas e validar CI antes de ativar a Série D.



## Série D — fundação modular (0.1.1.186)

- Banco nacional: 156 clubes cadastrados, 60 ainda jogáveis. D usa IDs 061–156, 2.304 novos atletas e 96 técnicos fictícios. Total de 3.744 atletas de clubes e 28 livres no banco padrão. Semente própria preserva A/B/C e os livres. Bancos completos antigos de 20, 40 ou 60 clubes recebem os novos IDs sem substituir personalizações; saves não são expandidos.
- Regulamento de 2026: 96 participantes, 16 grupos de seis, 10 rodadas, 480 jogos iniciais; quatro classificados por grupo. 64, 32, 16, 8, 4 e 2 participantes nas fases eliminatórias; playoffs paralelos com quatro eliminados nas quartas. São 610 jogos ao todo e seis acessos. `GroupKnockoutRules` descreve os formatos e cotas, `GroupKnockoutScheduleEngine` gera apenas o calendário inicial e pares da segunda fase na ordem B01–B32. Datas são simuladas, não tabela oficial. O REC (arts. 13–21, anexo B) prevê pênaltis no mata-mata principal; art. 21 tem regra específica para playoffs, vantagem da melhor campanha após empate por pontos e saldo. Essa distinção está cadastrada, mas ainda não executada.
- Pacote opcional `brasileirao_serie_d_2026.tmpack` usa nomes com UF para distinguir homônimos; siglas adaptadas para evitar duplicatas. Sem escudos, atletas ou valores oficiais. Editor importa D isoladamente ou A+B+C+D, e restaura nomes genéricos de uma divisão preservando o restante do banco. Os dados econômicos de clubes e atletas são fictícios. Cotas por fase da CBF de março de 2026 são referências cadastradas, ainda sem pagamentos.
- Fontes: https://stcbfsiteprdimgbrs.blob.core.windows.net/img-site/cdn/REC_Brasileiro_Serie_D_2026_2def4ff8f2.pdf ; https://www.cbf.com.br/futebol-brasileiro/noticias/competicoes-ranking/a/cbf-divulga-grupos-da-serie-d-de-2026 ; https://www.cbf.com.br/futebol-brasileiro/noticias/undefined/capital-x-goiania/com-aumento-nas-cotas-de-participacao-cbf-realiza-conselho-tecnico-da-nova-serie-d .
- D permanece bloqueada para carreiras e para o gerador principal até integração de fases, classificação, pênaltis, calendário global, finanças, acesso C/D e reposição de participantes via estaduais ou regra provisória explícita. C continua com 20 clubes. Não há alteração de esquema dos saves, workflow ou dependências. SDK 36 preservado. Não há novo log de erro anexado.
- Testes Dart adicionados: calendário por grupos, 32 pares, regras e migração/importação. Testes existentes do banco atualizados sem mudar a expectativa de 60 clubes ativos. Flutter/Dart e APK não executados (SDK ausente). Validação local Python de dados, metadados, ícones e ZIP. Próxima 0.1.1.187 (versionCode 188): motor esportivo da D, critérios de classificação, integração das fases e planejamento de transição C/D; não ativar até a virada ser segura.

## Série D — motor esportivo (0.1.1.187)

- Motor de fases `GroupKnockoutProgressionEngine`: 16 tabelas, 64 classificados, chaveamento B/C/D do Anexo B, quartas E01–E04 por campanha, semifinais F01/F02, playoffs F03/F04 e final G01. Mando da volta para melhores colocados na primeira fase e melhores campanhas nas demais. Classificação acumulada soma jogos mesmo contra eliminados; gols de pênaltis não contam. Desempate nos grupos com confronto direto agregado apenas entre dois empatados, cartões e sorteio determinístico. Mata-mata por agregado e pênaltis registrados; playoffs por pontos, saldo e vantagem da campanha anterior (interpretação operacional do art. 21, que remete à classificação final). Datas simuladas em intervalos de sete dias com prevenção de coincidência de datas no mesmo clube; não reproduzem a tabela real.
- O motor retorna classificação final por faixas de eliminação e seis promovidos como `CompetitionSeasonRecord`, sem persistir ou liquidar premiação automaticamente. `CompetitionStateEngine` reconstrói fases e `DivisionProgressionEngine.schedulePlayoffs` chama o gerador para D carregada; o seletor ainda bloqueia D. Partidas de uma fase incompleta não são recriadas; inconsistências bloqueiam o avanço. Não há migração de saves ou alteração SQL. Os 60 clubes jogáveis atuais permanecem intactos.
- `LowerDivisionTransitionPlan` valida expansão de C e manutenção de 96 clubes em D com IDs de reservas previamente cadastrados e qualificados: seis acessos, dois descensos e quatro reposições em 2026/2027; seis trocas em 2028 segundo os parâmetros da versão anterior. Não altera a virada efetiva e não substitui estaduais. O formato C ampliado, pool reserva, distribuição geográfica de novos grupos, integração de cotas, calendário completo e interface ainda pendem.
- Fonte: REC Série D 2026, arts. 6, 15–21, Anexo B (https://stcbfsiteprdimgbrs.blob.core.windows.net/img-site/cdn/REC_Brasileiro_Serie_D_2026_2def4ff8f2.pdf). Testes Dart adicionados para temporada sintética de 610 partidas, seis acessos, reserialização, pênaltis, campanha e reposição. Não executados: Flutter/Dart ausentes. Nenhum log novo anexado; workflow e SDK 36 preservados.
- Próxima 0.1.1.188 (versionCode 189): cotas por fase, objetivos, histórico persistido, preparação de clubes reservas e integração C/D; validar CI antes da ativação.

## Série D — administração e economia (0.1.1.188)

- `FinanceEngine.settlePlayedFixture` paga a cota de participação na primeira partida concluída de cada fase, para usuário e CPU. O lote de fixtures atualizado impede repetir pagamentos nas rodadas seguintes; a guarda de fixture persistida evita repetir jogo já salvo. Cotas da CBF 2026: 500 mil, 100 mil, 150 mil, 180 mil, 180 mil, 180 mil (playoffs), 180 mil (semifinal) e 300 mil (final); total programado R$ 65,56 milhões, sem o adicional de desfibrilador. Fonte: https://www.cbf.com.br/futebol-brasileiro/noticias/campeonato-brasileiro/serie-a/com-aumento-nas-cotas-de-participacao-cbf-realiza-conselho-tecnico-da-nova-serie-d . Pagamento na primeira partida é decisão do jogo, não cronograma oficial. Sem TV separada na D; patrocínio fictício de 12% da referência A em dez rodadas de grupos, sem duplicação nas eliminatórias. Salários iniciais e demais parâmetros já cadastrados preservados. Equilíbrio longitudinal ainda não medido.
- Fechamento anual persiste o resultado validado de 96 clubes e seis acessos em `competitionHistory`, sem segunda liquidação de cotas. Metas da diretoria: acesso, oitavas, passar da fase de grupos ou disputar a fase inicial; posição provisória por grupo/campanha e final pela classificação definitiva. Campos existentes de save e schema preservados.
- Oito reservas fictícias com IDs 157–164 em catálogo separado, fora do banco padrão de 156. `ReserveClubPool.prepare` materializa somente IDs selecionados explicitamente, com 24 atletas e um técnico por novo clube, preservando clubes já registrados e rejeitando IDs ativos/duplicados. Não é classificação estadual oficial, não representa a rotatividade anual completa da D e não altera automaticamente a composição de saves. Serve para preparar as quatro reposições líquidas em cada uma das duas expansões da C.
- D continua bloqueada no seletor. A virada C/D, grupos de temporadas seguintes, calendário global, telas e classificação estadual permanecem pendentes. Próxima 0.1.1.189 (versionCode 190): integrar a virada, geração e interface; validar CI antes de liberar. Testes Dart novos de cotas, patrocínio, histórico, metas e reservas; execução Flutter/Dart/APK pendente (SDK ausente). Sem novo log anexado.


## Série D — ativação e virada C/D (0.1.1.189)

- Série D selecionável em novas carreiras (temporada-base 2026); obrigatória para clube D, incluída no Mundo amplo, opcional no Personalizado. Rápido/Equilibrado A/B/C não carregam D automaticamente; saves anteriores não ganham competições. A estimativa de desempenho pondera a D pelo tamanho maior.
- Calendário de 16 grupos, classificação inicial, eliminatórias, seis acessos, verificação das 610 partidas antes de fechar temporada. Tela de classificação com seletor de grupo/campanha e fase, resultados, campeão e acessos. Mercado CPU também roda nas rodadas de grupos da liga principal.
- Virada usa resultados completos das divisões e aplica trocas A/B, B/C e C/D sobre a composição anterior. Reposição de quatro reservas fictícias por ano em 2027 e 2028, materializadas com elenco e técnico apenas quando entram. Mantém 96 clubes na D e amplia a C para 24 e 28; grupos D conservam vagas dos sobreviventes e recebem ingressantes em ordem de ID. Não representa classificação estadual nem regionalização oficial; rotatividade integral da D pendente. A partir de 2028/29, mantém provisoriamente seis acessos/descensos.
- CBF confirma manutenção do formato C em 2027 e dois grupos de 14, ida e volta, em 2028: https://www.cbf.com.br/futebol-brasileiro/noticias/campeonato-brasileiro-serie-c/a/titulo-do-maringa-encerra-ultima-serie-c-com-20-clubes . Nesta versão, a C de 2028 ainda usa provisoriamente o formato de 2027 com 28 clubes, calendário comprimido; adaptar o motor de grupos e descensos antes de declarar regulamento concluído. Datas simuladas. Sem alteração de schema ou dependências.
- Testes Dart adicionados para criação, save, calendário, duas viradas e histórico. Flutter/Dart indisponíveis: análise, testes e APK não executados. Próxima 0.1.1.190 (versionCode 191): formato C 2028, validação de integração e preparação da Copa Nacional. Nenhum log novo anexado.


## Copa Nacional — motor esportivo 2026

- `NationalCupQualification` congela ranking, vagas e semente em JSON independente; 20 clubes da A, quatro vagas especiais e 102 vagas estaduais provisórias, sem duplicar IDs. Recebe o ranking simulado do chamador e candidatos especiais (por exemplo campeões C/D); completa vagas sem estaduais/regionais usando esse ranking. Não representa o RNC real nem cotas estaduais. Não cria clubes ou elencos.
- `NationalCupEngine` implementa as nove fases, 155 partidas, pareamento inicial pelo ranking, sorteio de mandos, oito potes da segunda fase (A×H, B×G, C×F, D×E), grupos numerados e mandos do Anexo B até a quarta fase; quinta fase com dois blocos de 16; sorteios livres nas oitavas e quartas, chave fixa nas semifinais/final. Sorteios são determinísticos por semente e fase; a segunda fase é materializada depois da primeira, usando vencedores na ordem dos grupos. Final única com primeiro clube como referência administrativa; estádio neutro e remoção da vantagem de mando ainda pendentes.
- `CupFixtureCalendar` insere fases no calendário compartilhado sem modificar partidas existentes, com dois dias completos de descanso e sete dias mínimos entre pernas. Busca datas simuladas até 31/12; ausência de janela bloqueia a geração sem mutação. Necessário testar calendários completos reais do jogo e reservar janelas para fases futuras de todas as competições.
- Progressão por resultados completos, bloqueio de fases incompletas, pênaltis separados do placar, agregado sem gols fora (em dois jogos a comparação de pontos equivale ao saldo para definir vencedor). `CompetitionMatchResultEngine` registra pênaltis e cartões, `CompetitionStateEngine` reconstrói as fases. O motor não é chamado pelo avanço diário ainda; o plano de qualificação possui JSON próprio mas não está incorporado ao save da carreira. Sem mudança do schema, catálogo ativo, dependências ou workflow. Copa continua desabilitada. Somente temporada 2026; 128 clubes anunciados em 2027, distribuição operacional das fases ainda não implementada.
- Fonte oficial: REC Copa do Brasil 2026, arts. 2, 10–25, Anexo B: https://stcbfsiteprdimgbrs.blob.core.windows.net/img-site/cdn/REC_Copa_do_Brasil_2026_66989a5426.pdf ; potes: https://www.cbf.com.br/futebol-brasileiro/noticias/copa-brasil/a/sorteio-da-copa-do-brasil-sera-nesta-quarta-feira-confira-os-criterios .
- Testes Dart adicionados: qualificação, JSON, nove fases sintéticas, 155 partidas, idempotência, calendário e pênaltis. Flutter/Dart ausentes: não executados. Validação local Python de metadados, integridade ZIP e estrutura do chaveamento. Nenhum log de erro anexado.
- Próxima 0.1.1.192 (versionCode 193): persistir qualificação por temporada na carreira, integrar avanço diário e CPU/usuário, conciliar calendário dinâmico, disciplina (art. 25), final neutra e formato 2027; integrar finanças, objetivos, histórico e UI antes de liberar a Copa. Não ativar outras competições antes da conclusão.


## Série C ampliada e fundação da Copa Nacional (0.1.1.190)

- C com 28 clubes a partir de 2028: dois grupos de 14, turno e returno (26 rodadas, 364 partidas iniciais). Calendário mantém stage `main` e grava `groupId` C-A/C-B. Clubes distribuídos alternadamente por ID permanente, provisoriamente. Tabelas independentes; a ordem interna alterna a posição de cada grupo para classificar quatro por grupo e rebaixar três por grupo. Quadrangulares (24 jogos) e final (2 jogos) preservados provisoriamente: 390 jogos ao todo. A CBF anunciou os grupos e seis descensos, não todos os detalhes das fases finais; fonte: https://www.cbf.com.br/futebol-brasileiro/noticias/campeonato-brasileiro-serie-c/a/titulo-do-maringa-encerra-ultima-serie-c-com-20-clubes . Saves com calendário anterior sem grupos mantêm as partidas originais. Carreiras sem D continuam com 20 clubes; nenhuma expansão compulsória. Datas simuladas, não oficiais.
- Fechamento financeiro ajustado para 26 rodadas, classificação por grupo na receita e histórico final pela ordem de vagas. Validação do calendário verifica pares únicos, participantes e 26 rodadas completas; geração de quadrangulares bloqueada se faltar partida. Seletor de grupo e ordem de vagas na classificação. Resumo do save usa motor por competição. Esquema SQL, workflow e dependências preservados.
- Copa Nacional: definição planejada `br-national-cup` separada do catálogo ativo; `StagedCupRules` valida a composição por fase, entradas e IDs únicos; `NationalCupRules` define 126 clubes, nove fases e 155 jogos em 2026; primeira fase pareia ranking melhor x pior. As quatro primeiras fases e a final são únicas, fases 5–8 em ida e volta. REC arts. 2, 10–22: https://stcbfsiteprdimgbrs.blob.core.windows.net/img-site/cdn/REC_Copa_do_Brasil_2026_66989a5426.pdf . Prevê 128 clubes em 2027; distribuição por fase ainda não configurada. Sem sorteio, classificação estadual, motor de resultados, finanças, calendário ou ativação da Copa nesta entrega.
- Testes Dart novos para C 2028 e Copa; teste longitudinal da D ampliado até 2029. Flutter/Dart indisponíveis: análise, testes Dart e APK pendentes. Nenhum log novo anexado. Próxima 0.1.1.191 (versionCode 192): qualificação inicial da Copa, chaveamento, calendário e resolução de partidas únicas/ida e volta; manter identidade dos clubes.


## Atualização 0.1.1.192

A Copa Nacional possui integração experimental interna, fora do seletor. O plano de qualificação fica em `CompetitionSeasonState.nationalCupQualification`; os fixtures são compartilhados. O modo padrão não é alterado. Consulte `RELEASE_0.1.1.192.md` para regras e limitações.

## Atualização 0.1.1.193

Copa experimental: cotas e bilheteria no motor financeiro comum, consulta de fases e histórico. Meta esportiva consultiva e vagas continentais ainda sem alocação. Consulte `RELEASE_0.1.1.193.md`.

## Copa Nacional — revisão de saves e pós-jogo (0.1.1.195)

- Validação estrutural das fases completas e pendentes: temporada, IDs de jogo, grupos de confronto, quantidade e ordem das pernas, mandos, campo neutro, participantes únicos e placares válidos. Fase posterior antes da conclusão da anterior é rejeitada. Chaveamento completo salvo continua autoritativo (não é sorteado novamente); fases parciais mantêm a recuperação restrita da versão anterior. A verificação ocorre também no fechamento anual, com correção limitada de estado derivado desatualizado e conferência do cadastro de clubes. Não é recuperação universal de saves corrompidos.
- Calendário inicial não recua para o ano anterior; carreira experimental incompleta não atravessa 31/12 sem encerramento. Regras de pênaltis consultadas por temporada da partida. Nenhuma alteração no catálogo ativo ou presets.
- Pós-jogo: pênaltis registrados separados do placar regulamentar, agregado na orientação do jogo de volta, classificação/eliminação e campeão/vice. Resultado regulamentar e regra de recompensa PM preservados. Tela da Copa ganha filtro Meu clube, contagem de jogos por fase e vencedor do confronto. Pênaltis continuam automáticos; não foi criada disputa interativa.
- Testes Dart ampliados até 2028 (469 partidas de Copa em três temporadas sintéticas), avanço diário da CPU, proteção do jogo do usuário, recarga JSON, estrutura de fase, agregado e data inicial. Testes não executados localmente: Flutter/Dart indisponíveis; nenhuma compilação ou log novo recebido. Validações estáticas de versão, ícones, importações e ZIP realizadas. A Copa permanece experimental, pois CI, partida ao vivo, saves reais e equilíbrio financeiro longitudinal ainda precisam ser validados.
- Próxima 0.1.1.196 (versionCode 197): validar CI e APK, corrigir falhas efetivas, executar carreira completa com Copa e verificar finanças e calendário. Não iniciar Mineiro antes de cumprir critérios de ativação. Classificação estadual, formato pós-2026 e valores futuros continuam provisórios; vagas continentais ainda não concedidas.

## Copa Nacional — recuperação, diretoria e final (0.1.1.194)

- `NationalCupEngine` recupera somente jogos de fase parcial cuja identidade, participantes, mando e perna correspondam ao sorteio congelado; rejeita jogos ausentes de hoje ou anteriores, fase posterior existente, resultados históricos incompatíveis e IDs duplicados. `NationalCupCareerEngine` verifica fases encerradas e evidência de partida no histórico/contabilidade do usuário. A CPU verifica a Copa antes de selecionar partidas pendentes. A reposição de semifinal não repete a zeragem disciplinar se a fase já existia. Não há garantia de recuperação de saves corrompidos nem reconstrução de resultados perdidos; a contabilidade da CPU não mantém extrato individual completo.
- `CupFixtureCalendar` considera pernas já persistidas, mantém dois dias completos de descanso e sete dias entre pernas. O motor reserva o mínimo teórico de dias para fases subsequentes e tenta uma janela anterior se as datas preferenciais estiverem congestionadas. Não desloca partidas existentes, nem reduz descanso ou atravessa o ano; se nenhuma janela legal existir, falha explicitamente. As reservas são limites teóricos, não bloqueios de datas para todos os clubes.
- Meta da Copa afeta a confiança da diretoria em +5 pontos percentuais ao atingir a fase-alvo ou −5 por eliminação antes dela, zero enquanto indefinida/não classificada. Ajuste recalculado, não cumulativo, dentro da avaliação da liga após o primeiro jogo da liga; limites e demais critérios existentes preservados. Valores fictícios de design.
- CBF anunciou em 10/09/2026 a Arena Mané Garrincha, Brasília, como sede da final única. O jogo usa a identificação genérica “Estádio Nacional — Brasília” em 2026 e “Estádio neutro da federação” nos anos seguintes. Rótulo derivado do campo neutro e temporada, sem mudança de schema, exibido no calendário, pré-jogo, partida ao vivo e tela da Copa. Não modela estádio físico independente, capacidade, público ou deslocamento. Fonte: https://www.cbf.com.br/futebol-brasileiro/noticias/copa-brasil-masculino/a/brasilia-recebe-final-da-copa-do-brasil-2026 .
- Novos testes Dart cobrem restauração, rejeição histórica, pernas persistidas, congestionamento, rótulo neutro, diretoria e liquidação sintética de todos os 155/157 jogos em 2026/2027, sem duplicar cotas. Não executados localmente: Flutter/Dart indisponíveis. Não confundir liquidação sintética com equilíbrio real incluindo salários, mercado e calendário. Verificação de versão, ícones, importações relativas, integridade ZIP e preservação do workflow executadas separadamente. Nenhum log novo anexado.
- Copa ainda experimental: ativação exige CI verde, teste de avanço diário, partida do usuário e pênaltis, save/recarga, virada e estabilidade financeira/calendário em 2026–2028. Próxima 0.1.1.195 (versionCode 196): corrigir resultados de CI, validar integração/UX, calendário e finanças longitudinais; não habilitar Copa nem iniciar Mineiro antes das verificações.


## Correção do CI 118 (0.1.1.198)

- Log GitHub Actions `Gerar APK` nº 118, de 06/12/2026: versão 0.1.1.197 / build 198; Flutter 3.47.1; análise estática sem diagnósticos. Resultado: 478 testes aprovados e um reprovado (`career_hub_upgrade_test.dart`, linha 22), por expectativa textual antiga de `LeagueEngine.rebuildStandings`. APK não chegou a ser gerado.
- O repositório já utiliza `CompetitionStateEngine.rebuild` com estado, clubes e partidas da competição primária; o motor encaminha tabelas regulares ao motor de liga e trata grupos e eliminatórias. Atualizada a verificação do teste para exigir a chamada, os argumentos, a extração de standings e a posição do clube no resumo. Mantidas as demais verificações do hub; nenhum teste removido ou ignorado. Código esportivo, financeiro, SQLite e workflow inalterados.
- O CI 118 aprovou os testes da Copa Nacional, incluindo simulação sintética de 2026–2028, avanço diário, persistência, disciplina, calendário e liquidação financeira. Isso não substitui o teste em Android nem validação de todas as combinações de carreiras. Copa permanece experimental, com classificação estadual e regulamentos futuros provisórios.
- Verificação local: correspondência textual das novas expectativas com o repositório, metadados, ícones e integridade do ZIP; Flutter/Dart não disponíveis, portanto nova análise, suíte e APK pendentes. Próxima 0.1.1.199 (versionCode 200): confirmar CI e testar carreira experimental antes da liberação normal e do Mineiro.

## Correção do CI 117 (0.1.1.197)

- Log GitHub Actions `Gerar APK` nº 117, de 06/12/2026: versão 0.1.1.196 / build 197 confirmada; `flutter analyze --no-pub` interrompido com código 1 por 16 diagnósticos informativos `curly_braces_in_flow_control_structures`, sem erros de tipo reportados. Testes e APK não chegaram a executar.
- Corrigidas as 16 ocorrências em oito arquivos Dart, envolvendo estado da carreira, fases de grupos, mata-mata, Copa Nacional e finanças. Foram acrescentados blocos explícitos sem alterar condições, retornos, quebras ou pagamentos. Workflow, lints, dependências, SDK 36, saves e modo experimental preservados.
- Validações locais: comparação das correções com os locais do log, equivalência lexical após retirar as chaves inseridas, sincronização de versão, ícones e integridade do ZIP. Flutter/Dart indisponíveis no ambiente: não foi executada nova análise, testes Flutter nem geração de APK.
- Próxima 0.1.1.198 (versionCode 199): verificar o novo CI, corrigir eventuais falhas nos testes e validar a Copa em uma carreira experimental. Não iniciar Mineiro nem liberar publicamente a Copa antes de validar. Classificação estadual e regras futuras permanecem provisórias.

## Copa Nacional — compilação de teste (0.1.1.196)

- O workflow Gerar APK aceita a entrada manual booleana `national_cup_test` (padrão falso). O define `TATICA_NATIONAL_CUP_TEST=true` habilita uma chave desligada por padrão na etapa 3 de uma nova carreira, exclusivamente para Mundo amplo com quatro divisões carregadas. O controlador rejeita o pedido na compilação regular; a fábrica rejeita um universo insuficiente. Presets e catálogo ativo normais permanecem iguais. Saves existentes não recebem a Copa automaticamente.
- Os quatro APKs experimentais mantêm pacote, versionCode, assinatura e SDK da distribuição normal, mas os nomes dos Artifacts incluem `-copa-teste`. A geração ainda exige análise e testes; não há publicação de GitHub Release nem upload do artefato oficial de atualização neste modo. Faça backup antes de instalar: a compilação de teste não é um aplicativo separado e pode substituir a instalação normal se a assinatura permitir. Use um save novo e descartável.
- A reconciliação do estado derivado da Copa compara também o índice e todos os dados das fases, corrigindo estado obsoleto mesmo quando a quantidade de fases coincide. Sorteio, resultados, estatísticas e disciplina permanecem preservados. Não é reparo de resultados históricos perdidos.
- Testes Dart adicionados para reconciliação idempotente, exigência de Mundo amplo, preservação dos presets e bloqueio de publicação experimental. Sem SDK Flutter/Dart local e sem logs novos: execução Flutter, APK, testes de interface e simulação longitudinal ainda pendentes. Não considerar a Copa aprovada. Não iniciar Mineiro antes da validação.
- Próxima 0.1.1.197 (versionCode 198): analisar resultados do CI e teste no Android, corrigir falhas comprovadas e verificar calendário e finanças em carreira completa. A classificação e regras futuras permanecem provisórias.

