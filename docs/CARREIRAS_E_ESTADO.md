# Carreiras e estado — arquitetura após a refatoração

Repositório oficial: `https://github.com/adriedsonlemoz/Tatica-Manager`

Esta refatoração separa o ciclo de vida dos saves das regras de jogo para impedir que `GameController` concentre responsabilidades demais.

## Fluxo de abertura

```text
Splash
  ↓
CareerController.bootstrap()
  ↓
Central de Carreiras
  ├── Continuar última carreira
  ├── Abrir uma carreira existente
  └── Nova carreira
          ↓
     Perfil/origem do técnico
          ↓
     País > Campeonato > Série > Clube
          ↓
     Formação + mentalidade
          ↓
     Pressão + ritmo
          ↓
     CareerFactory
          ↓
     Save SQLite
          ↓
     GameController.attachCareer()
          ↓
     GameShell
```

## Responsabilidades

### `CareerController`

Responsável somente pelo ciclo de vida de carreiras:

- listar saves;
- criar carreira;
- abrir carreira;
- guardar qual foi a última carreira usada;
- fechar a carreira ativa e voltar ao menu;
- apagar um save.

### `GameController`

Mantém a sessão da carreira já aberta e as ações de jogo. Ele não decide mais qual save deve ser exibido na abertura do aplicativo.

A divisão adicional já foi aplicada no build `0.1.0+3`: partida ao vivo fica em `LiveMatchController` e compras, vendas e renovações ficam em `TransferController`. O `GameController` permanece como sessão consolidada da carreira.

## Banco local

O banco atual está na versão 3. O modelo de múltiplos saves criado na v2 continua o mesmo; a v3 acrescenta somente metadados leves de listagem.

`career_saves` deixa de ter um único registro fixo e passa a aceitar vários IDs de carreira. Cada linha guarda metadados leves para a Central de Carreiras e o payload completo em JSON.

Metadados:

- ID permanente da carreira;
- nome da carreira;
- técnico;
- clube;
- temporada;
- rodada;
- versão do schema;
- data de criação;
- última atualização.

A tabela `app_meta` guarda o ID da última carreira aberta. Na v3, `career_saves` também persiste um resumo derivado (identidade visual mínima, colocação, próximo jogo e total de rodadas), permitindo listar carreiras sem selecionar o payload JSON completo.

## Compatibilidade

O `onUpgrade` migra o banco antigo de save único para o modelo de múltiplos saves. O JSON de `CareerState` também possui valores de fallback para abrir saves criados antes dos campos `careerId`, `careerName`, `manager`, `createdAt` e `currentDate`. A partir do schema 3, a data atual da carreira é persistida para permitir avanço dia a dia sem perder compatibilidade com saves antigos.

## Nova carreira

A criação atual possui seis etapas:

1. escolher usar um técnico existente ou criar um novo;
2. selecionar/preencher o perfil do técnico;
3. país, campeonato, série e clube;
4. selecionar a profundidade das ligas do save;
5. formação;
6. mentalidade, pressão, ritmo e duração da partida.

Os uniformes não bloqueiam a criação. A primeira carreira usa automaticamente a identidade visual do clube. Personalização de uniforme deve ser um recurso opcional futuro e não uma dependência do motor da carreira.

## Calendário diário

A carreira mantém `CareerState.currentDate`. Novas carreiras começam três dias antes da primeira partida da temporada. `CareerCalendarEngine` avança exatamente um dia por ação e bloqueia o avanço quando a data atual é a data de uma partida pendente do clube do usuário.

Lesões e suspensões continuam contadas por rodadas; a passagem de dias recupera condição/fadiga, mas não apaga indisponibilidades esportivas. A rodada de indisponibilidade é consumida somente depois de todos os jogos da rodada terem sido simulados, antes de aplicar novas ocorrências.

## Schema 4 — notícias e histórico de partidas da temporada

A partir da `0.1.1.9`, `CareerState.currentSchemaVersion` era 4 e o payload também passou a guardar:

- `news`: acontecimentos persistentes do avanço diário e da disponibilidade do elenco;
- `matchHistory`: resultados completos da temporada atual, usados para abrir detalhes de partidas já disputadas no calendário;
- `seasonHistory`: continua acumulando os resumos de temporadas concluídas.

Saves anteriores recebem listas vazias para os novos campos ao serem lidos. Na virada de temporada, `matchHistory` é limpo para limitar o crescimento do save, enquanto `seasonHistory` e notícias relevantes permanecem.

`DailyCareerEngine` coordena eventos do dia sem deslocar regra de negócio para a Home. `CareerCalendarEngine` continua responsável apenas pela progressão da data e recuperação diária básica do estado dos clubes.

## Contratos e jogadores livres — 0.1.1.12

O ciclo de vida dos contratos usa `ContractLifecycleEngine` como regra única. Um vínculo é considerado vencido quando `endSeason < season`; por isso a virada de temporada incrementa primeiro a temporada e depois executa a mesma reconciliação usada pelo avanço diário e pela abertura de saves.

A reconciliação é idempotente: remove atletas vencidos dos clubes, preserva seus IDs/atributos/histórico, limpa `clubId`, adiciona uma única ocorrência em `freeAgents` e corrige a escalação do usuário quando necessário. Não houve alteração do schema do save nem do banco SQLite.


## Identidade de clubes e pacotes comunitários — 0.1.1.13

Os clubes base passaram a usar IDs neutros e imutáveis no formato `br-club-001` até `br-club-020`. Nome, apelido e sigla são identidade editável e nunca devem ser usados como chave persistente.

`ClubIdentityEngine` concentra validação, aplicação e migração de identidade. A Central de Carreiras permite editar o pacote padrão para novas carreiras ou a identidade de um save específico. Um save editado não altera os demais.

Saves anteriores com IDs vinculados aos nomes antigos são migrados de forma idempotente ao listar/abrir/editar a carreira. A migração atualiza referências de clube em elenco, calendário, classificação, histórico de temporada, notícias e histórico de partidas, sem trocar `Player.id`, resultados, dinheiro ou atributos. O campo `Club.nickname` possui fallback para `name`, portanto não exige mudança de schema do `CareerState` nem do SQLite.

Pacotes comunitários usam o formato JSON documentado em `docs/CLUB_IDENTITIES.md`. A versão 2 aceita identidade, estádio, uniformes, ícone, elencos e jogadores livres, sempre preservando os IDs permanentes e sem abrir caminho para alterar reputação, dinheiro, calendário ou resultados. O pacote padrão personalizado fica armazenado em `app_meta`, sem mudança de versão do banco.


## Editor completo do banco — 0.1.1.14

O pacote comunitário evoluiu para `tatica-manager-clubs` v2. O `ClubIdentityEngine` continua concentrando normalização/aplicação e passou a validar também estádio, três uniformes, ícone Base64, elencos e jogadores livres.

O editor padrão pode alterar a estrutura dos elencos antes de criar uma carreira, mantendo `Club.id` e `Player.id` como chaves permanentes. Clubes precisam manter de 20 a 30 atletas para respeitar os limites já usados pelo mercado/CPU.

Em uma carreira existente, a edição/importação preserva o conjunto global de IDs de jogadores e mantém estado transitório do save (lesão, disciplina, condição, fadiga, moral, estatísticas e histórico). Isso permite corrigir identidade, número, overall, atributos, contrato e apresentação sem apagar acontecimentos já ocorridos.

`ClubKit` persiste uniforme 1/2/3 em dados estruturados, e `Club.iconBase64` guarda o escudo/ícone local. A UI não decide regras de consistência: validação e aplicação permanecem no engine.

## Criação de carreira e perfil do técnico — 0.1.1.15

Na 0.1.1.15 a criação ainda usava três etapas, mas a UI foi dividida em componentes específicos (`ManagerProfileStep`, `ClubSelectionStep` e `CareerSetupStep`) para evitar concentração no fluxo principal. A seleção apresenta a hierarquia **Países > Brasil > Liga > Série A > Clubes** e usa grade de duas colunas. Cada card mostra `ClubBadge`, nome, orçamento e overall calculado sobre os 18 jogadores de maior overall do elenco carregado; a reputação do seed é apenas fallback quando não existe elenco.

`ManagerProfile` passa a persistir `displayName`, `nickname`, `nationality`, `ageAtStart`, `careerStartSeason` e `birthPlace`. A idade atual é derivada por temporada, sem mutação diária. `CareerState.managerHistory` guarda um snapshot do técnico por temporada (`ManagerCareerHistoryEntry`), permitindo exibir a trajetória no Histórico da carreira. O schema do payload da carreira passa para 5; o SQLite continua na mesma versão porque o perfil completo permanece dentro do JSON do save.

A preparação inicial reutiliza `ClubIdentityEngine.applyIdentityToClub`, garantindo que nome, estádio, escudo e três uniformes vistos no editor sejam os mesmos aplicados ao iniciar a carreira.


## Editor e criação visual — 0.1.1.17

A navegação de competição foi centralizada em `CompetitionCatalog` e reaproveitada pelo editor e pela criação: **País > Campeonato > Série > Clubes**. A criação passa a quatro etapas para separar formação/mentalidade de pressão/ritmo. `FormationMiniPitch` apenas visualiza os slots do `FormationCatalog`; não cria uma segunda regra de formação.

A origem do técnico passa a persistir `birthCountry`, `birthState` e `birthCity`, além do texto derivado `birthPlace`. O payload passa ao schema 6 e mantém fallback para saves sem os novos campos. Estados/cidades do Brasil ficam fora dos widgets em `assets/data/brazil_locations.json`, preparados para expansão por país. O catálogo inicial traz os 27 estados e 346 cidades selecionadas; a UI oferece entrada manual de município quando ele ainda não estiver na lista.

## Finanças, patrocínios e estádio — 0.1.1.44

A evolução financeira da 0.1.1.44 preserva o save atual e não cria um controlador paralelo. `FinanceEngine` continua responsável pela liquidação da rodada do clube do usuário e passa a delegar cálculos específicos para módulos menores:

- `SponsorshipEngine`: contratos ativos, valores anuais, duração, bônus de desempenho e receita por rodada;
- `StadiumEngine`: público projetado, bilheteria, camarotes/hospitalidade, lojas, alimentação, publicidade e custo operacional;
- `FinanceTransaction`: mantém lançamentos persistidos com categorias identificáveis para histórico e balanço.

`Club.sponsorships` e os níveis comerciais de `Stadium` são campos opcionais na serialização. Saves antigos recebem lista vazia/defaults de nível 1 e continuam carregando sem migração destrutiva ou alteração de IDs. Quando não há contrato persistido, `SponsorshipEngine` fornece contratos determinísticos padrão; negociações futuras podem persistir contratos reais na mesma estrutura.

O módulo visual de Estádio é próprio, mas não decide regras de partida. Ele representa a infraestrutura 2D e projeções financeiras. A arrecadação real continua sendo lançada pelo `FinanceEngine` no fechamento da rodada, evitando duplicar receitas ao abrir a tela.

## Carreira profissional do treinador — schema 8 (0.1.1.45)

`CareerState.managerCareer` persiste o vínculo profissional separadamente do histórico anual antigo. Ele registra passagens (`ManagerClubTenure`), estado empregado/desempregado e propostas (`ManagerJobOffer`). Saves anteriores que não possuem o campo recebem automaticamente uma passagem ativa pelo `userClubId` já persistido, sem migração destrutiva do SQLite.

As decisões de reputação, vagas, demissão, contratação e propostas ficam em `game/career/manager_career_engine.dart`; `GameController` somente coordena persistência e mensagens. Quando o técnico fica sem clube, `LeagueCatchUpEngine` pode resolver pelo Match Engine partidas cuja data ficou no passado antes de uma nova contratação, preservando a progressão da tabela sem mover lógica para widgets ou Flame.

`MatchFixture` também passa a persistir `competitionId`, `kickoffHour` e `kickoffMinute`, todos com fallback seguro para saves antigos.



## Mercado, Base e Caixa de Entrada — schema 9 (0.1.1.46)

A `0.1.1.46` amplia `CareerState` sem alterar IDs persistidos existentes. Os novos campos são opcionais na desserialização e recebem listas vazias quando ausentes, permitindo abrir diretamente saves do schema 8:

- `scoutingReports`: progresso de observação por `playerId`;
- `transferNegotiations`: propostas do usuário com valores, salário, duração, bônus, parcelas, resposta e interesse concorrente;
- `transferInstallments`: obrigações futuras de transferências parceladas;
- `inbox`: mensagens persistentes derivadas de `CareerEvent`, com flags de lida/importante/arquivada e referências acionáveis;
- `youthAcademy`: atletas da base com `Player.id` próprio e persistente; ao promover, o mesmo ID é movido para o elenco profissional.

O SQLite continua armazenando o payload JSON da carreira; não é criada arquitetura paralela. `CareerState.fromJson` normaliza o payload antigo para `currentSchemaVersion = 9`, e `CareerController.openCareer` completa somente estruturas deriváveis (como a base inicial e a caixa a partir de notícias existentes) antes de salvar novamente.

Parcelamentos novos comprometem o valor total no `transferBudget` no fechamento para impedir reutilização do orçamento, mas movimentam o `money` por entrada e parcelas mensais persistidas. Compras diretas antigas continuam à vista, preservando o comportamento anterior.

## Administração do clube — schema 10 (0.1.1.50)

`CareerState.clubAdministration` guarda o plano orçamentário do clube atual e as propostas de patrocínio. O campo é opcional na leitura: saves schema 9 recebem um plano derivado do caixa/orçamento existente e mantêm todos os IDs persistidos.

O plano separa transferências, salários, estrutura, categoria de base, estádio e outros departamentos. Transferências continuam usando `Club.transferBudget`; os demais valores são administrados pelo mesmo estado e investimentos no Estádio geram `FinanceTransaction` real.

Contratos aceitos permanecem em `Club.sponsorships`. Propostas pendentes, contrapropostas e decisões ficam no estado administrativo, chegam à Caixa de Entrada e expiram pelo avanço diário. Ao trocar de clube ou temporada, o engine prepara um plano compatível para o empregador atual sem transportar orçamento do clube anterior.


## Banco de técnicos — schema 11 (0.1.1.56)

`CareerState.managers` passa a persistir a base de técnicos da carreira usando o próprio `ManagerProfile`, sem criar controller ou armazenamento paralelo. Cada técnico possui ID estável independente do nome exibido e pode estar associado a um clube, livre ou ser o personagem controlado pelo usuário.

`ManagerProfile` mantém todos os campos antigos e acrescenta, com fallback, `id`, `birthDate`, `currentClubId`, `contractUntilSeason`, `reputation`, `style`, `preferredFormation`, `preferredMentality`, `experienceYears`, `overall` e `userCreated`. O técnico do usuário continua em `CareerState.manager`; a lista `managers` é o banco completo e mantém a mesma instância lógica por ID, evitando duplicação durante a criação da carreira.

Saves schema 10 ou anteriores sem `managers` são normalizados em memória: o técnico do usuário é preservado e recebe ID estável quando necessário; os demais clubes recebem referências derivadas de seus IDs e do `managerName` já persistido. Nenhum `Club.id`, `Player.id`, fixture, resultado, negociação ou regra do Match Engine é recalculado pela migração. Na próxima persistência normal do save, o banco já é gravado no schema 11.


## Seleção de ligas — schema 12 e SQLite v3 (0.1.1.75)

`CareerState.leagueSetup` passa a persistir a profundidade das competições do save com `LeagueLoadLevel.full`, `background` e `unloaded`. A configuração pertence à carreira; não remove nem altera dados do catálogo instalado. Saves schema 11 ou anteriores sem o campo são normalizados para schema 12, mantendo completas as competições que já existiam em seus fixtures e preservando IDs.

`CareerLeaguePlanner` usa somente `CompetitionCatalog` para os presets Rápido, Equilibrado, Mundo amplo e Personalizado. A série que contém `userClubId` é sempre forçada como completa. `CareerFactory` materializa em `CareerState.clubs` somente clubes de competições carregadas, de forma que os loops existentes de recuperação diária, contratos e CPU não percorrem ligas `unloaded` quando o catálogo crescer.

O Match Engine não foi duplicado. `CpuFixtureResolver` roteia competições completas ao `MatchEngine.simulate` existente; apenas partidas CPU de uma competição explicitamente `background` podem usar `BackgroundFixtureResolver`, que retorna placar e estatísticas agregadas sem timeline. Flame permanece exclusivamente visual. Como o catálogo da 0.1.1.75 ainda contém apenas a Série A, todos os jogos reais atuais continuam no caminho completo.

A competição principal passa a derivar seus clubes, fixtures e quantidade total de rodadas. `seasonComplete`, `currentRound`, a temporada seguinte e o rateio de patrocínio deixam de assumir funcionalmente 38 rodadas, embora a Série A atual continue gerando 38.

SQLite v3 mantém `payload` como fonte integral do save, mas adiciona colunas de resumo para a Central de Carreiras. A migração v2 -> v3 lê cada save existente uma única vez para preencher o resumo; depois disso, `listSaves()` não seleciona o payload completo. Isso reduz leitura, alocação e desserialização ao abrir a Central de Carreiras sem transformar o estado da carreira em tabelas paralelas.

A seleção fica imutável depois da criação nesta etapa. Ativar/desativar ligas no meio de uma carreira continua considerado inseguro enquanto não houver política explícita para calendário, classificação, resultados, estatísticas e histórico já disputados. A análise completa está em `docs/LEAGUE_LOADING.md`.

## Fundação multi-competição — schema 13 (0.1.1.76)

`CareerState` passa a persistir `primaryCompetitionId` e um `CompetitionSeasonState` independente por `competitionId`. Cada estado competitivo mantém participantes, progresso/rodada, classificação, estatísticas de jogadores, disciplina e fases da competição. Os campos legados `standings` e `roundIndex` continuam como espelho da competição principal para preservar telas e saves existentes durante a transição.

`fixtures` permanece como calendário global da carreira. Essa decisão permite que um mesmo clube dispute mais de um torneio na mesma temporada sem criar calendários paralelos que desconhecem conflitos de data. `CompetitionCalendarEngine` reconcilia os fixtures das competições carregadas e pode deslocar partidas de menor precedência quando o mesmo clube teria jogos incompatíveis na mesma janela.

`MatchFixture` passa a suportar, de forma opcional e retrocompatível, `stageId`, `groupId`, `tieId` e `leg`. A Série A conserva os IDs históricos de fixture; novas competições usam `competitionId` no prefixo para evitar colisões entre rodadas equivalentes de torneios diferentes.

Estatísticas e disciplina competitivas são armazenadas por torneio. Lesão, condição, fadiga, moral e os totais globais da temporada continuam pertencendo ao `Player`, enquanto gols/cartões/suspensões de uma competição são atualizados no respectivo `CompetitionSeasonState`. O espelho disciplinar antigo do jogador é mantido para a competição principal.

O Match Engine existente não foi substituído nem reescrito: ele continua recebendo os dados da partida e devolvendo `MatchResult`. `MatchCareerImpactEngine` aplica esse resultado ao estado correto da carreira, e `CompetitionSimulationEngine` coordena partidas exclusivamente CPU por data. Competições `full` continuam usando o Match Engine; somente competições explicitamente `background` podem usar a resolução estatística leve já existente. Flame continua exclusivamente visual.

O catálogo distingue escopo (`nationalLeague`, `regionalLeague`, `domesticCup`, `continental`, `world`) e formato (`leagueDoubleRoundRobin`, `leagueSingleRoundRobin`, `knockout`, `groupAndKnockout`, `singleMatch`). Nenhuma competição fictícia é cadastrada nesta fundação. Regulamentos de mata-mata/grupos que ainda não existem no jogo permanecem explicitamente sem gerador, evitando criar calendários incorretos por suposição.

Saves schema 12 são normalizados para schema 13 preservando IDs de clubes e fixtures, transformando a competição principal existente no primeiro estado competitivo. A migração de identidade também percorre participantes, classificações e tabelas internas de fases/grupos para impedir referências antigas quando um pack renomeia/remapeia clubes.

## Histórico de competições (0.1.1.184)

`competitionHistory` é opcional nos saves anteriores e armazena a classificação final e os acessos por ID permanente. O registro é persistido junto ao saldo de prêmios, prevenindo nova liquidação da mesma temporada. Não exige migração SQL nem duplica clubes.

## Série C — regulamento e estabilidade (0.1.1.185)

- REC CBF 2026, arts. 16, 20–22, 25–26 e 40: https://stcbfsiteprdimgbrs.blob.core.windows.net/img-site/cdn/REC_Brasileiro_Serie_C_2026_f894bdfed3.pdf . Primeira fase: pontos, vitórias, saldo, gols, vermelhos, amarelos e sorteio reproduzível. Quadrangulares: confronto direto pelo agregado apenas entre dois clubes empatados nos critérios anteriores, antes dos cartões. Mando da final: pontos, vitórias, saldo e sorteio; classificação combinada dos eliminados inclui cartões.
- Resultados novos da C, tanto ao vivo quanto CPU, persistem estatísticas de cartões por fixture; o placar da disputa de pênaltis é opcional e separado dos gols regulamentares. Disputa automática com cinco cobranças por lado, encerramento antecipado e alternadas se necessário; chance fictícia de 76% por cobrança, sem participação manual ou animação. Campos JSON opcionais, schema SQLite inalterado. Fixtures históricos sem cartões conservam o desempate legado na fase afetada; final antiga empatada sem pênaltis mantém seu vencedor legado, sem inventar placar.
- Ao gerar quadrangulares pela primeira vez, zera os amarelos acumulados, preservando suspensões, vermelhos e estatísticas; não repete ao recuperar uma partida. Recuperação de partidas futuras dos grupos e final pelos IDs, mandos e datas originais quando há âncora compatível; não recupera resultados históricos. Validação adicional de pares e participantes dos grupos.
- Testes Dart novos: cartões, confronto direto, serialização antiga/nova, disciplina, recuperação futura, pênaltis e idempotência. Testes de múltiplas temporadas existentes preservados. Não há SDK Dart/Flutter no ambiente; execução de testes, análise, APK, simulação financeira longitudinal e benchmark continuam pendentes. Sem novos logs anexados. Não há alteração dos parâmetros financeiros de 184, da identidade de clubes, dos pacotes ou do workflow.
- Próxima 0.1.1.186 (versionCode 187): fundação modular da Série D, depois integração do acesso e expansão da C conforme regulamentos por temporada, condicionada à validação do CI. Mantém 20 clubes na C até existir uma divisão inferior carregada. Calendário oficial exato, regras de inscrição, disciplina histórica incompleta e pênaltis interativos ainda não implementados.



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

## Correção de leitura SQLite no Android (0.1.1.199)

- Captura da etapa 2 da nova carreira: `Row too big to fit into CursorWindow`, consulta de `app_meta/default_club_identity_pack`. O pacote JSON inteiro era retornado em uma única coluna; saves completos tinham o mesmo risco. A versão instalada na captura não é identificável.
- `SqliteLargeTextReader` consulta o comprimento em bytes e lê fatias SQL de no máximo 128 KiB (`CAST AS BLOB`, `substr`), dentro de uma transação consistente. Reconstrói os bytes antes de decodificar UTF-8 e rejeita leituras incompletas. Aplica-se ao pacote padrão, demais valores de app_meta via loadAppValue, payload de carreira e leitura nas migrações V1/V2. A listagem permanece restrita a metadados. Sem alteração do schema SQLite v5, formatos JSON, escrita, dados existentes, dependências ou workflow. Não há limpeza automática nem truncamento de pacotes.
- Na nova carreira, o botão fica desabilitado durante o carregamento e oferece nova tentativa quando a leitura falha. Mantida a política anterior de decodificação de pacotes inválidos. Leitura em blocos reduz o tamanho por linha retornada, mas ainda reconstrói o JSON completo em memória; não elimina limites de RAM ou problemas de banco efetivamente corrompido.
- Executado `python3 tool/verify_sqlite_large_text.py` no SQLite local: recuperação byte a byte de JSON sintético de 5.131.538 bytes nos três caminhos de tabela, incluindo Unicode em fronteira de bloco, NULL, vazio, ausente, NUL e tamanho exato. Quatro testes Dart adicionados com executor simulado; Flutter/Dart não disponíveis, portanto análise, suíte, APK, teste do CursorWindow real e migrações Android pendentes. Testar atualização sobre instalação que reproduziu a falha, nova carreira e abertura de saves grandes, sem limpar dados. Fazer backup antes de atualizar.
- Copa Nacional segue experimental; nenhuma expansão esportiva nesta correção. Próxima 0.1.1.200 (versionCode 201): verificar CI, testar a leitura em Android e retomar validação da Copa antes do Mineiro.

