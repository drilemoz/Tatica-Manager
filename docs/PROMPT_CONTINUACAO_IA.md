# Prompt para continuar o Tática Manager 2 em outra IA

Copie o bloco abaixo e envie à IA junto com o ZIP/repositório mais recente do projeto.

```text
Você vai continuar o desenvolvimento do projeto Tática Manager 2.

REPOSITÓRIO OFICIAL
https://github.com/adriedsonlemoz/Tatica-Manager

STACK
Flutter + Dart, Riverpod, SQLite (sqflite) e Flame apenas para a representação visual 2D da partida.

VERSÃO ATUAL DESTE HANDOFF
Release visível: 0.1.1.177
Android versionCode: 178
pubspec: 0.1.1+178

O workflow Gerar APK 115 da versão 0.1.1.176 passou na análise estática sem problemas e aprovou 419 de 420 testes. A única falha foi `transfer_ui_structure_test.dart`, que proíbe `ScaffoldMessenger.of` no perfil do jogador. A confirmação da opção de compra de empréstimo foi extraída para `player_market_dialogs.dart`; o resultado usa `showGameNotice`, com sucesso ou falha conforme o retorno real do controlador. A compra continua condicionada à confirmação e usa o mesmo `TransferController.exerciseLoanOption`. O teste original foi preservado e ampliado com verificações da delegação e do aviso. Nenhuma alteração no motor, saves, SDK 36, assinatura, atualizador ou workflow.

Validação local: inspeção das condições do teste estrutural, sincronização de versão, verificação dos ícones e integridade do ZIP. Flutter/Dart indisponíveis neste ambiente; a nova versão ainda precisa passar na análise estática, testes e geração de APK no CI. Os 419 testes aprovados referem-se à versão anterior.

Próxima etapa: após aprovação do CI, expansão dos campeonatos em outro chat, na versão 0.1.1.178, versionCode 179. As pendências de mercado da 0.1.1.175 permanecem; testes integrados aprovados na versão anterior não substituem balanceamento em uso real.

Correção pontual do workflow Gerar APK 114: `flutter analyze --no-pub` encerrou com código 1 por seis ocorrências de `curly_braces_in_flow_control_structures` em quatro arquivos Dart. Foram adicionadas as chaves aos blocos condicionais, sem modificar condições, retornos, exceções ou valores. Regras de mercado, contratos, finanças, saves, SDK 36, assinatura, atualizador e workflow preservados.

Validação local: comparação textual das alterações, metadados e integridade dos ícones e do ZIP. Flutter/Dart indisponíveis neste ambiente; análise estática completa, testes Dart (incluindo cinco temporadas) e geração dos APKs ainda precisam passar no CI.

Planejamento histórico da 0.1.1.176: expansão dos campeonatos após aprovação do CI. A 0.1.1.177 foi necessária para corrigir o teste do workflow 115. As pendências de mercado da 0.1.1.175 permanecem.


Auditoria de encerramento da fase de transferências: compras facultativas da CPU no vencimento passam a preservar três folhas dos pré-contratos e consultar a folha recalculada após outras movimentações do dia. A reposição de entressafra também desconta essa margem. Teste integrado ampliado para cinco campeonatos (2026–2030, 1.900 partidas previstas), com registros de compras CPU, pré-contratos, empréstimos, proteção de vagas, unicidade de vínculos/parcelas, conservação salarial e conciliação contábil. Teste de regressão da opção CPU e atualização da expectativa obsoleta de três notas de release. Sem execução Dart/Flutter neste ambiente; não afirmar que o balanceamento foi aprovado. Sem alteração de schema, recursos, regras de janela ou Gemini.
Planejamento original da 0.1.1.175: expansão dos campeonatos após aprovação do CI. A 0.1.1.176 foi usada para corrigir o workflow 114; a 0.1.1.177 corrigiu o teste do workflow 115; expansão prevista a partir da 0.1.1.178, versionCode 179, após aprovação do CI. Pendências do mercado: multas rescisórias automáticas, negociação personalizada de cláusulas e contrapropostas de empréstimo, comissões próprias de empréstimos, trilha permanente de retornos/conversões e balanceamento confirmado.

Central de transferências com cabeçalho compacto, janela visível e painel financeiro separado, consultando caixa, reservas, orçamento, folha, pré-contratos e vagas no motor existente. Busca dentro da lista, mantida ao trocar de aba, filtros avançados e por posição, ordenação por qualidade (padrão existente), nome ou idade, contagem e limpeza de filtros. Histórico com controles roláveis; contratos com busca por nome/posição, ordenação por vencimento/nome/salário e filtro de vencimento pelos indicadores existentes, sem barra duplicada. Áreas seguras nas telas e folhas modais do mercado. Oculta ação de contraproposta de empréstimo que não executava negociação; não implementa nova regra. Sem alterações no motor financeiro, regras de transferências, saves, recursos, workflow ou Gemini. Testes estruturais adicionados, ainda não executados no Flutter; validação visual em dispositivo e balanceamento multitemporada pendentes.
Próxima: 0.1.1.175, versionCode 176 — auditoria final, correções e testes integrados; expansão dos campeonatos somente em outro chat após estabilização.

Cláusulas de empréstimo: opção facultativa exercida pelo usuário no perfil antes do vencimento, sem reserva de compra até o exercício; obrigação de compra reserva caixa e verba desde a proposta e cria parcela persistente no ato da assinatura. Na maturidade o vínculo se torna definitivo, com dívida pendente se faltar caixa. A CPU avalia opção recebida na maturidade, mas ainda não gera propostas com cláusulas. Preço mínimo para cedente CPU: valor de mercado; salário definitivo fixado na proposta, contrato até o fim do segundo ano após a compra. Cláusulas acordadas podem ser executadas fora das janelas normais. Taxa, folha compartilhada e saves legados preservados, sem migração de schema. Cinco testes Dart adicionados, não executados neste ambiente sem SDK. Pré-contratos, reserva de vagas para retorno, geração de cláusulas pela CPU e balanceamento multitemporada pendentes. Gemini permanece adiado.

Empréstimos: salário contratual preservado, percentual do receptor persistido e folha efetiva recalculada a partir dos vínculos a cada estado/carregamento. Saves anteriores assumem 100% no receptor. Taxa única compromete caixa e verba nas propostas abertas e movimenta os dois clubes na conclusão, com lançamento no livro-caixa do usuário. A Central permite pedir empréstimos de atletas elegíveis, escolher participação salarial e prazo dentro do contrato; CPU pode oferecer 75% e analisa excedentes. A CPU cedente exige 50% ou taxa equivalente a dois salários nas propostas do usuário. Sem retroatividade e sem nova tabela de banco. Testes Dart adicionados, não executados por falta do SDK no ambiente. Opção/obrigação de compra, pré-contratos, capacidade futura após retorno e balanceamento seguem pendentes.

Primeira etapa da reforma do mercado: validade de cinco dias para respostas e acordos, encerramento de propostas ao fechar a janela ou mudar o vínculo, IDs únicos por tentativa, revalidação de caixa e orçamento reservado, teto esportivo/financeiro da CPU, proteção de alvos em negociação e conclusão de empréstimos com validação do prazo e caixa. Sem mudança de schema. Flutter/Android e balanceamento de múltiplas temporadas pendentes.
Próxima etapa: pré-contratos, capacidade futura de elenco e inteligência de mercado CPU; preservar funcionamento offline e manter Gemini apenas como plano futuro.

Correções da virada: parcelas liquidadas em 1º de janeiro pertencem ao ano da data de pagamento; orçamentos são conciliados após partidas e na inicialização da nova temporada. Última partida simulada pela CPU pode fechar a temporada sem perder receitas nem cobrar o dia duas vezes. Teste integrado de duas temporadas (760 jogos no motor real, mercado CPU, despesas diárias, parcelas, premiações e serialização) verifica conciliação do livro-caixa e limites de orçamento. Testes Flutter ainda pendentes; não há afirmação de balanceamento comprovado, nem mudanças retroativas ou de schema.

Custos operacionais do estádio passam de cobrança por rodada para competência diária do custo mensal, inclusive na entressafra, para usuário e CPU. Demanda por ingressos muito caros deixa de ter piso artificial de 52%, evitando maximizar bilheteria apenas com preço extremo. Sem retroatividade ou alteração do schema; calibragem integral de múltiplas temporadas e Flutter pendentes.

Corrige o lint do workflow 109. Estacionamento e museu creditados em jogos em casa, inclusive em competições adicionais, com lançamentos distintos na categoria estádio. Testes adicionados, pendentes no Flutter.

Revisão semanal da CPU quando o caixa livre fica abaixo de três folhas mensais: lista até um excedente por revisão, com teto de três listados e proteção do elenco mínimo, posições, atletas-chave, emprestados e negociações abertas. Recrutamento dá preferência moderada a listados e exclui emprestados. Nenhum crédito ou redução salarial artificial; a venda depende do mercado. Testes de regressão e exercício contábil isolado de 24 meses adicionados, ainda não executados no Flutter.

Corrige os dois lints do workflow 108. Renovações da CPU preservam três folhas mensais após as luvas e compromissos; atletas emprestados não são renovados pelo clube receptor. Concilia diariamente a verba de transferências de todos os clubes com o caixa livre, preservando a parcela já reservada para propostas abertas. Sem alterar saldo, obrigações, schema ou motor de partidas. Testes de regressão adicionados; Flutter/Android ainda pendentes.

Base comunitária experimental Brasileirão 2026 integrada como opção explícita no editor padrão (20 clubes, 480 atletas, atributos e valores simulados, sem escudos reais ou técnicos reais). Mantém banco fictício original e saves existentes; exige confirmação e salvar. Músicas OGG reduzidas, 15 locuções em OGG mono, ícone de interface 512 px, artes-fonte e efeitos de campo WAV preservados. Conciliação diária de verbas departamentais com caixa livre; reduz limites proporcionalmente sem cancelar obrigações nem repor verbas automaticamente. Flutter/Android ainda pendentes.

Premiação simulada da Série A na virada da temporada (R$ 2 a 12 milhões por posição, para os 20 clubes); TV por partida principal entre R$ 250 e 500 mil conforme torcida e classificação. Prêmios entram no caixa, não na verba de transferências, e são excluídos da previsão mensal de receitas. Alerta de caixa livre negativo no avanço diário, no máximo uma vez por clube/mês. Sem alteração de schema ou retroatividade; valores de jogo, não oficiais. Testes Flutter pendentes.

Virada de temporada: salários dos dias saltados, vencimentos de parcelas e retorno de empréstimos são processados. Reposição normal da CPU exige luvas e três folhas mensais de reserva; o clube do usuário não recebe reforços normais automáticos. Exceção emergencial de elenco mínimo 16 e goleiro (até 30 atletas), sem luvas e com salário de R$ 2.000/mês. Verba de transferências limitada ao caixa menos parcelas. Sem retroatividade ou novo schema.

Novidade desta base: existe uma carteira global de Pontos de Manager fora dos saves e das finanças dos clubes. `RewardController` centraliza o estado; `RewardRules` centraliza os valores; e `SqliteCareerRepository`, como `RewardRepository`, grava carreira, evento idempotente, transações, saldo e progresso na mesma transação SQLite. Partidas usam `match:<careerId>:<fixtureId>` e temporadas usam `season:<careerId>:<season>`. A Home exibe apenas um chip compacto, o pós-jogo detalha os créditos e objetivos confirmados no fechamento da temporada mostram “Objetivo concluído”. Não crie gatilhos para copa, promoção, conquistas ou compras sem que suas condições reais existam no jogo. A carteira começa em zero e não há pagamento retroativo de saves antigos. Na 0.1.1.141, `GlobalNoticeHost` passou a exibir recompensas com prioridade pelo topo em qualquer tela; notícias persistem leitura; o Avançar Dia possui bloqueio e duração mínima; o Dia de Jogo não rola; tipografia e primeira apresentação da carreira foram revisadas. A 0.1.1.142 corrige os erros de análise estática apontados pelo workflow 95. A 0.1.1.143 reorganiza somente as áreas confirmadas no vídeo: transmissão/fim de jogo, afastamento de nomes no campo, disciplina do jogador, prioridades do Auxiliar e menu Mais. A 0.1.1.144 organiza o Elenco por setores, exibe idade e estado real sem repetir posição, destaca indisponibilidades, compacta o resumo do clube e remove a folga inferior excessiva depois de Configurações no menu Mais. A 0.1.1.145 renova o áudio da partida com ambiente tratado para loop, novos efeitos de chute/trave/defesa/gol/pênalti defendido e menor ganho da torcida de fundo, sem tocar no Match Engine. A 0.1.1.146 substitui a voz principal por 15 locuções WAV da mesma identidade vocal, diferencia gol de mandante/visitante e mantém TTS apenas como fallback, também sem alterar o Match Engine. A 0.1.1.147 corrige o único teste do workflow 100 mantendo Sobre / Novidades com exatamente três releases recentes. A 0.1.1.148 remove completamente o fallback TTS dos eventos, força as 15 locuções WAV oficiais e converte-as para 48 kHz estéreo; não altera o Match Engine. Preserve essas integrações sem mover saldo de PM para os saves ou finanças dos clubes e sem alterar o Match Engine por motivos visuais.

Mercado CPU e obras respeitam caixa reservado para parcelas e propostas; orçamentos exibem limites efetivos sujeitos ao caixa compartilhado. Não há desconto retroativo nem mudança de schema. A conciliação acumulada e as consequências de insolvência continuam pendentes.

A 0.1.1.153 cobra salários diariamente no avanço do calendário, proporcional aos dias do mês, para todos os clubes, sem retroatividade. Reservas de caixa consideram parcelas não pagas e propostas abertas pelo valor integral; compras e renovações revalidam o caixa na conclusão. A reserva é lógica, não uma conta separada. Intervalo saltado entre temporadas, mercado automático CPU e conciliação departamental ainda precisam de revisão.

A 0.1.1.152 separa Artifacts por ABI e processa finanças de ambos os clubes nos jogos novos, com data real e sem retroatividade; salários ainda por rodada. A 0.1.1.151 corrige o workflow 105 removendo setup-android v3 (pacote legado tools) e usando tool/setup_android_sdk.sh; sincroniza testes de layout da versão anterior. A 0.1.1.149 introduziu a distribuição AL Sistemas e a central de atualização. A 0.1.1.150 melhora a legibilidade, remove o atalho duplicado Elenco, ajusta a Escalação e corrige a configuração do Android SDK no CI.

ANTES DE ALTERAR QUALQUER CÓDIGO
1. Leia AI_HANDOFF.md.
2. Leia README.md.
3. Leia docs/PROMPT_MESTRE.txt.
4. Leia as documentações da pasta docs relacionadas à área que será modificada.
5. Inspecione a implementação atual. Não assuma que o projeto ainda está na arquitetura descrita em versões antigas dos documentos.

REGRA CENTRAL
Continue sobre o projeto Flutter existente. NÃO reconstrua o app novamente, NÃO converta de volta para React/Capacitor e NÃO crie uma segunda arquitetura paralela.

ARQUITETURA
Mantenha domínio, engines, persistência, estado e UI separados.

- lib/domain: modelos e regras fundamentais sem dependência de Flutter.
- lib/game: engines do jogo.
- lib/features: telas e widgets por funcionalidade.
- lib/app/state: controladores Riverpod.
- lib/core: banco, save, tema, plataforma e utilitários.
- Flame deve representar a partida, não decidir o resultado.

CONTROLADORES ATUAIS
- CareerController: múltiplos saves, criar/abrir/listar/excluir carreira.
- GameController: sessão da carreira ativa, escalação, tática, persistência e temporada.
- LiveMatchController: partida ao vivo, substituições, conclusão da rodada e efeitos pós-jogo.
- TransferController: compra, venda, renovação, contratos e integração financeira.

Não volte a concentrar tudo no GameController.

MATCH ENGINE
O Match Engine já foi modularizado. Preserve os módulos de força, probabilidade, seleção de jogadores, eventos, timeline, estatísticas e trajetória. match_engine.dart deve continuar principalmente como orquestrador.

FLUXO DE NOVA CARREIRA
Bootstrap → Central de Carreiras → Nova carreira → Escolha do técnico (existente ou criado) → Competição/clube → Seleção de ligas do save → Formação → Mentalidade/pressão/ritmo → Assinatura visual do contrato → Home.

A carreira suporta múltiplos saves. Não reintroduza save único global.

VERSIONAMENTO — OBRIGATÓRIO EM TODA ENTREGA
A fonte canônica da versão visível é VERSION.
O padrão visível é A.B.C.D, por exemplo 0.1.1.110.
O pubspec usa A.B.C+build; esse build é também o versionCode Android.
Antes de qualquer nova entrega, incremente a versão. Partindo deste handoff, a próxima normalmente será 0.1.1.178 com versionCode > 178.

Atualize VERSION e o build do pubspec.yaml, depois execute:
python3 tool/versioning.py sync
python3 tool/versioning.py verify

Nunca deixe:
- VERSION com uma versão;
- app.json/AppInfo com outra;
- pubspec/Android/APK com build ou versão antiga;
- ZIP com metadados divergentes.

O arquivo al-sistemas.json foi removido na 0.1.1.109 e não deve ser recriado. Preserve na raiz:
- VERSION
- app.json
- pubspec.yaml

CI / CRITÉRIO DE CONCLUSÃO
Não considere a entrega pronta até passar:
- python3 tool/versioning.py verify
- flutter pub get
- flutter analyze
- flutter test
- flutter build apk --release

O workflow Gerar APK valida pacote, versão, ABI e assinatura de cada APK; publica quatro APKs em Artifacts independentes e release oficial na main assinada com update.json. Preserve o identificador alsistemas.taticamanager, SDK 36 e central de atualização. Consulte docs/DISTRIBUICAO_ANDROID.md.

BUGS/ALTERAÇÕES RECENTES QUE DEVEM SER PRESERVADOS
- correção da sobreposição do botão Começar carreira;
- correção de conteúdo escondido pela navegação inferior;
- tela animada de assinatura do contrato ao iniciar carreira;
- fullscreen imersivo reforçado no Android;
- negociação com valor mínimo/contraproposta e valores formatados;
- taxa de transferência afeta orçamento e salário entra na folha mensal;
- múltiplas carreiras;
- controladores separados;
- Match Engine modular;
- manifesto/versionamento para AL Sistemas;
- calendário diário persistido no save;
- tela de preparação no dia da partida;
- lesões, suspensões e baixa condição bloqueiam escalação;
- partida dividida em primeiro tempo, intervalo e segundo tempo;
- resumo pós-jogo ampliado;
- Sobre / Novidades, contato e apoio por Pix.
- novo ícone oficial com Adaptive Icon Android e catálogo AppIcon iOS;
- build release alinhado em JVM 17 para Java e Kotlin;
- venda pelo Elenco por proposta da CPU com confirmação;
- compra e renovação em janelas centralizadas;
- histórico da carreira e revisão de fim de temporada;
- quatro APKs são publicados em Artifacts independentes; pubspec.lock não deve ser publicado.
- calendário mensal e partidas clicáveis;
- avanço diário com notícias, recuperação, propostas e alertas de contratos;
- janelas de transferências;
- narração e resumo com nomes completos dos clubes e tipos de eventos claros.
- áudio modular com 5 faixas OGG de menu, faixa atual/seleção/próxima música, efeitos de interface/partida, volumes separados e arquivos personalizados; o áudio reage aos MatchEvent somente na apresentação.
- narração falada opcional por TTS do aparelho, com liga/desliga e volume próprios; apenas lances relevantes são falados e replay não repete a voz.
- clubes padrão fictícios com IDs neutros permanentes `br-club-001` a `br-club-020`.
- editor de nome, apelido e sigla na Central de Carreiras, por padrão global ou por save.
- importação comunitária v2 para clube, estádio, uniformes, ícone e jogadores, com IDs persistentes protegidos e migração automática de IDs legados.
- mercado CPU com análise de carências por posição, contratação de agentes livres e transferências direcionadas entre clubes; o clube do usuário nunca é movimentado automaticamente.
- mercado CPU com venda estratégica, concorrência controlada por alvos, proteção financeira e notícias persistentes usando CareerEvent.
- propostas recebidas da CPU são negociáveis pelo usuário com aceitar, recusar e contrapropor; continuam persistidas no CareerEvent e nunca executam venda automática do clube do usuário.
- engines de mercado recebem o universo de clubes da carreira e tratam IDs como opacos, sem depender de Série A, prefixo brasileiro ou exatamente 20 clubes.
- mercado CPU mantém prioridade estável durante a janela, perfil financeiro e até três alvos alternativos, tentando substituto se o primeiro deixar de ser viável.
- Home possui classificação compacta com jogos, vitórias, empates, derrotas, saldo e pontos, além de painel informativo para avançar o dia.
- criação de carreira usa cards menores; Formação fica isolada e Mentalidade passa para a etapa visual de Pressão/Ritmo.
- calendário da liga mantém 12/04 como primeira referência, mas as rodadas usam cadência configurável com diferentes dias da semana e mínimo de descanso; preserve os testes de intervalo e a abertura por `competitionId` para futuras competições.
- jogadores possuem avatares 2D determinísticos por `Player.id` como fallback e podem receber foto personalizada normalizada no editor do banco; forma recente, condição, fadiga e cartões são expostos por componentes reutilizáveis de Elenco/Escalação sem duplicar regras do Match Engine.

Esses itens ainda precisam de validação no APK/aparelho quando aplicável. Se um problema continuar no dispositivo, corrija a causa sem desfazer a arquitetura.

PRÓXIMAS PRIORIDADES
1. Validar a 0.1.1.107 no GitHub Actions, incluindo `flutter analyze`, testes e build release.
2. Em aparelho, validar aceleração/frenagem, pênaltis, retorno à formação e estabilidade dos nomes em partidas completas.
3. Testar abertura da Central de Carreiras com múltiplos saves antigos e novos após a migração SQLite v2 -> v3.
4. Exercitar avanço diário, jogos CPU, mercado e contratos para confirmar que a configuração persistida não altera a Série A atual.
5. A próxima expansão de dados pode adicionar a Série B real usando o estado por competição já existente; antes de estaduais/copas, implementar somente o regulamento/calendário específico de cada torneio.
6. Manter alteração de ligas após o início da carreira bloqueada até existir reconstrução segura de calendário, tabela, resultados e estatísticas.

```


## Seleção de ligas por carreira — 0.1.1.75

A criação possui uma etapa de configuração do mundo do save baseada em `CompetitionCatalog`. Não criar ligas fictícias: apenas competições reais cadastradas podem aparecer. A liga do clube do usuário deve permanecer `full`.

`CareerState` schema 12 persiste `CareerLeagueSetup`. Ligas `unloaded` não entram no estado de novas carreiras; `background` permanece preparada para mercado/contratos e resolução estatística CPU; `full` continua no Match Engine. Não criar segundo Match Engine e não mover lógica para Flame.

SQLite v3 mantém o payload integral, mas a Central de Carreiras usa colunas de resumo e não seleciona `payload` em `listSaves()`. Preservar essa otimização e a migração v2 -> v3.

A troca de ligas após o início do save continua desabilitada até haver regras explícitas para reconstrução de calendário, classificação, resultados e estatísticas. Consulte `docs/LEAGUE_LOADING.md`.


## Fundação multi-competição — 0.1.1.76 / schema 13

A carreira agora possui estado competitivo independente por `competitionId` através de `CompetitionSeasonState`, incluindo participantes, progresso, classificação, estatísticas, disciplina e fases. `CareerState.fixtures` continua sendo o calendário global, e `primaryCompetitionId` define qual torneio alimenta os espelhos legados `standings`/`roundIndex` e as telas que ainda trabalham com uma competição principal.

Preserve `CompetitionCalendarEngine`, `CompetitionStateEngine`, `CompetitionSimulationEngine` e `MatchCareerImpactEngine`. Não mova essas responsabilidades para `GameController` e não crie um novo Match Engine. O Match Engine atual deve continuar simulando a partida e retornando `MatchResult`; o impacto competitivo é aplicado depois no estado correspondente.

O mesmo clube pode participar de vários torneios carregados. Estatísticas e suspensões são por competição; lesões, condição, fadiga e moral continuam globais. Fixtures novos podem persistir `stageId`, `groupId`, `tieId` e `leg`; a Série A deve conservar seus IDs históricos e novas competições devem usar IDs que incluam `competitionId`.

O catálogo já diferencia ligas nacionais/regionais, copas nacionais, torneios continentais e mundiais, mas a 0.1.1.76 não adiciona dados fictícios. Ao inserir Série B, estaduais, Copa do Brasil, Libertadores ou outras competições, cadastre somente dados/regras reais e implemente o gerador do formato específico quando necessário. Não use um gerador genérico inventado de mata-mata/grupos.

Saves schema 12 devem migrar para schema 13 sem alterar IDs persistentes. Alterar o conjunto de ligas carregadas depois que a carreira começou continua bloqueado; mudança de emprego só pode tornar principal/promover uma competição que já fazia parte do save.

## Release 0.1.1.162

Patrocínios: cotas inteiras por rodada, sem duplicação de categorias ativas; bônus segue G4/5º–10º, conforme texto das novas propostas. Previsão de 30 dias: média recente de receitas recorrentes (inclui meses vazios após o primeiro registro), folha e custo operacional atuais por dia e parcelas de saída vencidas ou a vencer. Vendas, prêmios, obras e luvas não são tratados como recorrentes; recebíveis de transferências não são antecipados. Estimativa não garante receitas, não prevê calendário de partidas ou despesas extraordinárias futuras. Sem alteração do schema ou retroatividade. Testes Flutter pendentes.

## Release 0.1.1.163

Parcelas de transferência são deduplicadas por ID, priorizando registros já pagos. Vencimentos válidos são processados por data e ID; parcelas sem caixa permanecem pendentes (outras parcelas disponíveis podem ser pagas). Valores não positivos, IDs vazios e pagamentos ao próprio clube não movimentam caixa. Reservas, previsão e entressafra usam a mesma deduplicação. Transferências para o próprio clube são rejeitadas. Sem ajuste retroativo de saldos; registros conflitantes com o mesmo ID mantêm o primeiro, salvo se houver registro pago. Testes Flutter pendentes.


## Continuidade imediata — 0.1.1.177

O workflow Gerar APK 115 da versão 0.1.1.176 passou na análise estática sem problemas e aprovou 419 de 420 testes. A única falha foi `transfer_ui_structure_test.dart`, que proíbe `ScaffoldMessenger.of` no perfil do jogador. A confirmação da opção de compra de empréstimo foi extraída para `player_market_dialogs.dart`; o resultado usa `showGameNotice`, com sucesso ou falha conforme o retorno real do controlador. A compra continua condicionada à confirmação e usa o mesmo `TransferController.exerciseLoanOption`. O teste original foi preservado e ampliado com verificações da delegação e do aviso. Nenhuma alteração no motor, saves, SDK 36, assinatura, atualizador ou workflow.

Validação local: inspeção das condições do teste estrutural, sincronização de versão, verificação dos ícones e integridade do ZIP. Flutter/Dart indisponíveis neste ambiente; a nova versão ainda precisa passar na análise estática, testes e geração de APK no CI. Os 419 testes aprovados referem-se à versão anterior.

Próxima etapa: após aprovação do CI, expansão dos campeonatos em outro chat, na versão 0.1.1.178, versionCode 179. As pendências de mercado da 0.1.1.175 permanecem; testes integrados aprovados na versão anterior não substituem balanceamento em uso real.

## Histórico — 0.1.1.176

Correção pontual do workflow Gerar APK 114: `flutter analyze --no-pub` encerrou com código 1 por seis ocorrências de `curly_braces_in_flow_control_structures` em quatro arquivos Dart. Foram adicionadas as chaves aos blocos condicionais, sem modificar condições, retornos, exceções ou valores. Regras de mercado, contratos, finanças, saves, SDK 36, assinatura, atualizador e workflow preservados.

Validação local: comparação textual das alterações, metadados e integridade dos ícones e do ZIP. Flutter/Dart indisponíveis neste ambiente; análise estática completa, testes Dart (incluindo cinco temporadas) e geração dos APKs ainda precisam passar no CI.

Planejamento histórico da 0.1.1.176: expansão dos campeonatos após aprovação do CI. A 0.1.1.177 foi necessária para corrigir o teste do workflow 115. As pendências de mercado da 0.1.1.175 permanecem.

## Histórico — 0.1.1.175

Auditoria de encerramento da fase de transferências: compras facultativas da CPU no vencimento passam a preservar três folhas dos pré-contratos e consultar a folha recalculada após outras movimentações do dia. A reposição de entressafra também desconta essa margem. Teste integrado ampliado para cinco campeonatos (2026–2030, 1.900 partidas previstas), com registros de compras CPU, pré-contratos, empréstimos, proteção de vagas, unicidade de vínculos/parcelas, conservação salarial e conciliação contábil. Teste de regressão da opção CPU e atualização da expectativa obsoleta de três notas de release. Sem execução Dart/Flutter neste ambiente; não afirmar que o balanceamento foi aprovado. Sem alteração de schema, recursos, regras de janela ou Gemini.

Planejamento original da 0.1.1.175: expansão dos campeonatos após aprovação do CI. A 0.1.1.176 foi usada para corrigir o workflow 114; a 0.1.1.177 corrigiu o teste do workflow 115; expansão prevista a partir da 0.1.1.178, versionCode 179, após aprovação do CI. Pendências do mercado: multas rescisórias automáticas, negociação personalizada de cláusulas e contrapropostas de empréstimo, comissões próprias de empréstimos, trilha permanente de retornos/conversões e balanceamento confirmado.

## Histórico — 0.1.1.174

Central de transferências com cabeçalho compacto, janela visível e painel financeiro separado, consultando caixa, reservas, orçamento, folha, pré-contratos e vagas no motor existente. Busca dentro da lista, mantida ao trocar de aba, filtros avançados e por posição, ordenação por qualidade (padrão existente), nome ou idade, contagem e limpeza de filtros. Histórico com controles roláveis; contratos com busca por nome/posição, ordenação por vencimento/nome/salário e filtro de vencimento pelos indicadores existentes, sem barra duplicada. Áreas seguras nas telas e folhas modais do mercado. Oculta ação de contraproposta de empréstimo que não executava negociação; não implementa nova regra. Sem alterações no motor financeiro, regras de transferências, saves, recursos, workflow ou Gemini. Testes estruturais adicionados, ainda não executados no Flutter; validação visual em dispositivo e balanceamento multitemporada pendentes.

Próxima: 0.1.1.175, versionCode 176 — auditoria final, correções e testes integrados; expansão dos campeonatos somente em outro chat após estabilização.

## Histórico — 0.1.1.173

Histórico global consultável com busca por jogador, clube ou operação e filtro do próprio clube. Compras diretas da CPU após a rodada passam a gerar registros concluídos persistentes, deduplicados pelo ID da notícia, sem novos débitos ou reservas. Negociações novas registram nome do atleta e data efetiva da conclusão; registros legados usam a data da proposta explicitamente identificada. Pré-contratos são exibidos pelo início previsto; compras CPU antigas aparecem quando a notícia ainda está disponível. Observação pode ser encerrada e relatórios completos deixam de acumular dias; contraproposta gerada na tentativa de execução recebe novo prazo de cinco dias. Não há reconstrução de negócios antigos apagados, nem trilha independente de retornos e conversões de empréstimo ou reposições automáticas de entressafra. Três testes Dart adicionados, ainda não executados. Sem mudança do schema SQLite. Gemini adiado.

Próxima: 0.1.1.174, versionCode 175 — reformulação da interface de transferências e contratos; 175 auditoria e testes. Expansão dos campeonatos em outro chat.

## Histórico — 0.1.1.172

Contratos novos e renovados registram luvas totais, comissão de 5% incluída, cláusula de referência de saída (duas vezes o valor de mercado na assinatura, limitada a R$ 1 bilhão) e bônus por vitória de 1% do salário mensal por participante não emprestado. Agências fictícias estáveis por ID do atleta. A cláusula limita a exigência de preço da CPU, sem liberar automaticamente o atleta nem remover as proteções esportivas. Transferências permanentes centralizam o débito das luvas no motor; a CPU paga duas folhas nas compras diretas e novas propostas permanentes ao usuário, respeitando caixa e reservas. Pacotes negociados de valor zero continuam válidos. Compras de empréstimos não geram taxa nova. Pré-contratos preservam comissão e luvas já pagas, termos novos definidos na ativação. Contratos legados ativos não recebem encargos retroativos; JSON compatível sem migração SQLite. Bônus lançado em folha no caixa de ambos os clubes conforme participantes e resultado, com proteção de partida já registrada; não incluído nas projeções fixas. Três testes Dart adicionados, não executados por falta do SDK. Multas de rescisão unilateral, negociação personalizada das cláusulas, comissão específica em empréstimos e revisão do balanceamento continuam pendentes.

Próxima: 0.1.1.173, versionCode 174 — histórico global, olheiros e negociações; 174 interface; 175 auditoria e testes. Expansão dos campeonatos somente em outro chat após estabilização.

## Histórico — 0.1.1.171

Empréstimos CPU–CPU com opção ou obrigação de compra, usando a mesma execução de empréstimos e parcelas; revisão nos dias 8 e 22 das janelas, até um negócio por revisão e dois por receptor por temporada. Atletas de até 28 anos, excedentes e úteis ao receptor, com proteção de posições, vagas, pré-contratos e caixa reservado. Taxa de um salário, 75% da folha no receptor, cláusula pelo valor de mercado; obrigação apenas se houver carência numérica e capacidade financeira, senão opção. Histórico persistido; central do usuário filtra negócios de terceiros, noticiados no arquivo da carreira. Pré-contratos consideram interesse no destino e registram comissão de 5% dentro do pacote de duas folhas já cobrado (sem débito adicional), legado assume zero. Relatório completo mostra estatísticas atuais, nota, jogos aptos sem atuar e estimativa de interesse; painel rolável. Quatro testes de regressão adicionados, não executados por ausência de Flutter/Dart. Sem alteração de schema SQLite. Empresários com identidade própria, comissões nas demais operações, histórico global navegável e reforma geral da interface continuam pendentes. Gemini adiado.

Próxima: interface e histórico global, comissões nas demais operações, validação do CI.

## Histórico — 0.1.1.170

Correção dos nove lints do workflow 111; valor de mercado revisto a cada cinco participações conforme notas recentes (−2,5% a +3,5%) e na virada conforme evolução técnica, idade e potencial. Contador de jogos aptos sem atuar persistido no JSON, padrão zero em saves antigos, reinício ao atuar, mudar de clube ou iniciar temporada. Após cinco jogos sinaliza busca por espaço no perfil; peso adicional nas vendas CPU, sem remover proteções esportivas. Interesse de transferência permanente considera diferença de reputação, moral, listagem e oportunidades; salário mínimo pode subir em destinos menos desejados. CPU usa o mesmo piso ao buscar alvos de outros clubes e ao gerar propostas ao usuário. Não modifica dinheiro, salários vigentes, cláusulas assinadas nem o schema SQLite. Quatro testes Dart adicionados, ainda não executados. Empréstimos CPU-CPU com cláusulas, comportamento em pré-contratos, empresários, olheiros e interface ampla continuam pendentes. Gemini adiado.

Próxima: empréstimos CPU-CPU com cláusulas, empresários e olheiros. Validar CI e múltiplas temporadas.

## Histórico — 0.1.1.169

Pré-contratos autônomos da CPU de julho a dezembro, inclusive em dias sem partida e na entressafra. O mesmo motor valida salários, luvas, vaga e caixa; somente despesas do clube do usuário entram no seu livro-caixa. Notícias registram acordos, inclusive perda futura de jogador do usuário. Planejamento projeta vencimentos, retornos, obrigações de compra e pré-contratos; não presume renovação ou exercício de opção. A CPU protege três salários mensais dos reforços já acordados nas decisões de compra, renovação e geração/revalidação de propostas; isso é margem de decisão, não débito antecipado. Carência numérica exige posição primária, prioridades sem candidatos viáveis permitem outras posições e o mercado reavalia utilidade antes da execução. Renovações priorizam carência, qualidade e potencial; venda de emprestado é bloqueada e veterano caro com reposição equivalente recebe maior prioridade de venda. Sem novo esquema de save. Limites provisórios: até dois pré-contratos CPU por revisão, dois por clube por temporada, uma assinatura por clube por revisão, revisão nos dias 1, 8, 15, 22 e 29. Cinco testes de regressão adicionados; Flutter/Dart, compilação e balanceamento multitemporada pendentes. Empréstimos CPU-CPU com cláusulas, comportamento e valorização aprofundados, empresários e interface ainda pendentes. Gemini adiado.

Próxima: comportamento e valorização dos jogadores, interesse em mudar de clube, cláusulas e empréstimos CPU-CPU. Validar regressões e múltiplas temporadas no workflow.
