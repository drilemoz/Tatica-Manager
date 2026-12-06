# Carregamento de ligas por carreira

## Objetivo

A seleção de ligas pertence ao **save**, não ao banco instalado. O catálogo de competições continua sendo a fonte do mundo disponível e nenhuma liga é apagada da instalação quando fica fora de uma carreira.

A primeira implementação usa somente as competições reais já cadastradas em `CompetitionCatalog`. Desde 0.1.1.178, o catálogo contém Brasil / Liga Nacional / Séries A e B. Desde 0.1.1.179, ambas as divisões estão habilitadas.

Desde 0.1.1.183, as três divisões nacionais estão habilitadas. A normalização percorre os vínculos de promoção e descenso transitivamente; a Série C não pode ficar descarregada em novas carreiras conectadas. Saves antigos não são expandidos.

## Análise da arquitetura anterior

Antes da 0.1.1.75, a criação assumia implicitamente um único campeonato completo:

- `CareerFactory` materializava todos os `clubSeeds` no `CareerState`;
- `CareerState` possuía um único conjunto de `fixtures`, `standings` e `roundIndex` e partes da aplicação ainda assumiam 38 rodadas;
- o pacote de identidade já carregado pela tela de criação era lido novamente no `CareerController.createCareer`;
- `CareerCalendarEngine.advanceDay` recuperava os jogadores de todos os clubes existentes no save;
- `CpuManagerEngine.runRound` processava todos os clubes do save no ciclo de contratos/mercado;
- os outros jogos da rodada eram resolvidos com `MatchEngine.simulate`, mesmo quando eram CPU x CPU;
- `SqliteCareerRepository.listSaves()` lia e desserializava o payload JSON completo de todos os saves para obter escudo, colocação e próximo jogo.

Com uma única Série A esses custos são aceitáveis, mas cresceriam diretamente quando o catálogo recebesse novos países e divisões.

## Modelo persistido — CareerState schema 13

`CareerState.leagueSetup` continua guardando um `CareerLeagueSetup` com:

- `preset`: `fast`, `balanced`, `broad` ou `custom`;
- mapa `competitionId -> LeagueLoadLevel`;
- níveis `full`, `background` e `unloaded`.

Regras:

1. a competição que contém o clube do usuário é sempre normalizada para `full`;
2. IDs de clubes e competições não são renomeados;
3. clubes de competições `unloaded` não são materializados no novo save;
4. ligas fora do save continuam intactas no catálogo/banco de instalação;
5. saves anteriores que não possuem `leagueSetup` são lidos como legado e suas competições já existentes ficam `full`; saves schema 12 são promovidos para o estado multi-competição do schema 13.

A seleção não pode ser alterada depois que a carreira começa nesta etapa. Adicionar ou remover competições no meio do save exigiria definir reconstrução de calendário, rodadas, resultados, tabela, estatísticas e histórico. Isso deve ser projetado separadamente antes de ser liberado.

## Presets na criação

`CareerLeaguePlanner` gera e normaliza os presets usando exclusivamente `CompetitionCatalog`:

- **Rápido**: mantém a liga do clube do usuário completa e prioriza o menor mundo ativo;
- **Equilibrado**: reserva espaço para combinação de ligas completas e segundo plano;
- **Mundo amplo**: marca como completas as competições realmente disponíveis;
- **Personalizado**: permite escolher manualmente os níveis, exceto descarregar a liga do usuário.

A UI mostra apenas `Desempenho estimado: Rápido / Normal / Pesado`. RAM, threads e números internos não são expostos ao jogador.

Com o catálogo atual de uma única liga, os presets naturalmente resultam no mesmo mundo efetivo: a Série A completa. Quando novas competições reais forem adicionadas ao catálogo, elas passam a aparecer automaticamente na etapa sem precisar criar dados de demonstração.

## Partidas CPU e Match Engine

Não existe segundo Match Engine.

`CpuFixtureResolver` apenas decide **qual resolução já permitida deve ser usada** conforme o nível persistido da competição:

- `full` -> continua chamando `MatchEngine.simulate`;
- `background` -> usa `BackgroundFixtureResolver`, que gera placar e estatísticas agregadas determinísticas sem timeline visual;
- a partida do jogador continua no fluxo do Match Engine atual.

`BackgroundFixtureResolver` não usa Flame, não produz animação e não toma responsabilidade pela partida do jogador. Flame continua somente como representação visual da timeline calculada pelo Match Engine.

Nesta release não existem fixtures reais de uma segunda competição no catálogo, portanto o caminho de segundo plano fica preparado e testado sem alterar os resultados atuais da Série A.

## Temporada, tabela e número de rodadas

A partir do schema 13, `CompetitionSeasonState` mantém progresso, classificação, estatísticas e disciplina independentes por `competitionId`. `CareerState.fixtures` continua sendo o calendário global, enquanto `primaryCompetitionId`, `standings` e `roundIndex` permanecem como espelho compatível do torneio principal.

A conclusão da temporada considera todas as competições carregadas que possuem estado no save. A geração da temporada seguinte recria cada estado separadamente e reconcilia os calendários. Para a Série A atual o resultado continua sendo 38 rodadas.

Fixtures também persistem `stageId`, `groupId`, `tieId` e `leg`, preparando fases e mata-matas sem criar outro Match Engine. Consulte `docs/MULTI_COMPETITION_FOUNDATION.md`.

## CPU, mercado, contratos e avanço diário

Somente clubes de competições carregadas entram em `CareerState.clubs` nas novas carreiras. Por consequência, os loops existentes de:

- recuperação diária;
- contratos;
- mercado CPU;
- desenvolvimento;
- gerenciamento de elenco;

não percorrem clubes de ligas `unloaded`.

Clubes de ligas `background`, quando existirem no catálogo real e forem selecionados, continuam no save e podem participar do mercado/contratos. A resolução de suas partidas pode usar o caminho estatístico mais barato.

## SQLite v3 e listagem dos saves

O payload JSON integral continua em `career_saves.payload` e continua sendo a fonte da carreira aberta.

SQLite v3 acrescenta somente metadados derivados para a Central de Carreiras: identidade visual mínima do clube do usuário, colocação, próximo adversário/data/local e total de rodadas. A migração v2 -> v3 calcula esse resumo uma única vez para saves existentes.

`listSaves()` consulta apenas essas colunas e não seleciona `payload`. Assim, abrir a Central de Carreiras deixa de transferir/desserializar todos os jogadores, fixtures, técnicos, mercado e histórico de cada save apenas para montar cards.

## Gargalos que permanecem preparados para evolução futura

- O payload de uma carreira aberta continua sendo um JSON único no SQLite. Com muitas ligas completas, o tamanho do save ainda crescerá conforme os clubes efetivamente carregados.
- O `CpuManagerEngine` continua executando mercado/contratos sobre todos os clubes carregados, como desejado para ligas completas e de segundo plano. Se o mundo crescer muito, frequência e profundidade da CPU de background podem ser reduzidas em uma etapa específica, sem mover essa lógica para `GameController`.
- Não é seguro habilitar troca de ligas após a criação até existir política explícita para calendário, resultados e estatísticas já disputados.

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


## Série C ampliada e fundação da Copa Nacional (0.1.1.190)

- C com 28 clubes a partir de 2028: dois grupos de 14, turno e returno (26 rodadas, 364 partidas iniciais). Calendário mantém stage `main` e grava `groupId` C-A/C-B. Clubes distribuídos alternadamente por ID permanente, provisoriamente. Tabelas independentes; a ordem interna alterna a posição de cada grupo para classificar quatro por grupo e rebaixar três por grupo. Quadrangulares (24 jogos) e final (2 jogos) preservados provisoriamente: 390 jogos ao todo. A CBF anunciou os grupos e seis descensos, não todos os detalhes das fases finais; fonte: https://www.cbf.com.br/futebol-brasileiro/noticias/campeonato-brasileiro-serie-c/a/titulo-do-maringa-encerra-ultima-serie-c-com-20-clubes . Saves com calendário anterior sem grupos mantêm as partidas originais. Carreiras sem D continuam com 20 clubes; nenhuma expansão compulsória. Datas simuladas, não oficiais.
- Fechamento financeiro ajustado para 26 rodadas, classificação por grupo na receita e histórico final pela ordem de vagas. Validação do calendário verifica pares únicos, participantes e 26 rodadas completas; geração de quadrangulares bloqueada se faltar partida. Seletor de grupo e ordem de vagas na classificação. Resumo do save usa motor por competição. Esquema SQL, workflow e dependências preservados.
- Copa Nacional: definição planejada `br-national-cup` separada do catálogo ativo; `StagedCupRules` valida a composição por fase, entradas e IDs únicos; `NationalCupRules` define 126 clubes, nove fases e 155 jogos em 2026; primeira fase pareia ranking melhor x pior. As quatro primeiras fases e a final são únicas, fases 5–8 em ida e volta. REC arts. 2, 10–22: https://stcbfsiteprdimgbrs.blob.core.windows.net/img-site/cdn/REC_Copa_do_Brasil_2026_66989a5426.pdf . Prevê 128 clubes em 2027; distribuição por fase ainda não configurada. Sem sorteio, classificação estadual, motor de resultados, finanças, calendário ou ativação da Copa nesta entrega.
- Testes Dart novos para C 2028 e Copa; teste longitudinal da D ampliado até 2029. Flutter/Dart indisponíveis: análise, testes Dart e APK pendentes. Nenhum log novo anexado. Próxima 0.1.1.191 (versionCode 192): qualificação inicial da Copa, chaveamento, calendário e resolução de partidas únicas/ida e volta; manter identidade dos clubes.


## Atualização 0.1.1.192

A Copa Nacional possui integração experimental interna, fora do seletor. O plano de qualificação fica em `CompetitionSeasonState.nationalCupQualification`; os fixtures são compartilhados. O modo padrão não é alterado. Consulte `RELEASE_0.1.1.192.md` para regras e limitações.

## Atualização 0.1.1.193

Copa experimental: cotas e bilheteria no motor financeiro comum, consulta de fases e histórico. Meta esportiva consultiva e vagas continentais ainda sem alocação. Consulte `RELEASE_0.1.1.193.md`.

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

