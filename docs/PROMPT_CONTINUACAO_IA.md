# Prompt para continuar o Tática Manager 2 em outra IA

Copie o bloco abaixo e envie à IA junto com o ZIP/repositório mais recente do projeto.

```text
Você vai continuar o desenvolvimento do projeto Tática Manager 2.

REPOSITÓRIO OFICIAL
https://github.com/adriedsonlemoz/Tatica-Manager

STACK
Flutter + Dart, Riverpod, SQLite (sqflite) e Flame apenas para a representação visual 2D da partida.

VERSÃO ATUAL DESTE HANDOFF
Release visível: 0.1.1.199
Android versionCode: 200
pubspec: 0.1.1+200

## Correção de leitura SQLite no Android (0.1.1.199)

- Captura da etapa 2 da nova carreira: `Row too big to fit into CursorWindow`, consulta de `app_meta/default_club_identity_pack`. O pacote JSON inteiro era retornado em uma única coluna; saves completos tinham o mesmo risco. A versão instalada na captura não é identificável.
- `SqliteLargeTextReader` consulta o comprimento em bytes e lê fatias SQL de no máximo 128 KiB (`CAST AS BLOB`, `substr`), dentro de uma transação consistente. Reconstrói os bytes antes de decodificar UTF-8 e rejeita leituras incompletas. Aplica-se ao pacote padrão, demais valores de app_meta via loadAppValue, payload de carreira e leitura nas migrações V1/V2. A listagem permanece restrita a metadados. Sem alteração do schema SQLite v5, formatos JSON, escrita, dados existentes, dependências ou workflow. Não há limpeza automática nem truncamento de pacotes.
- Na nova carreira, o botão fica desabilitado durante o carregamento e oferece nova tentativa quando a leitura falha. Mantida a política anterior de decodificação de pacotes inválidos. Leitura em blocos reduz o tamanho por linha retornada, mas ainda reconstrói o JSON completo em memória; não elimina limites de RAM ou problemas de banco efetivamente corrompido.
- Executado `python3 tool/verify_sqlite_large_text.py` no SQLite local: recuperação byte a byte de JSON sintético de 5.131.538 bytes nos três caminhos de tabela, incluindo Unicode em fronteira de bloco, NULL, vazio, ausente, NUL e tamanho exato. Quatro testes Dart adicionados com executor simulado; Flutter/Dart não disponíveis, portanto análise, suíte, APK, teste do CursorWindow real e migrações Android pendentes. Testar atualização sobre instalação que reproduziu a falha, nova carreira e abertura de saves grandes, sem limpar dados. Fazer backup antes de atualizar.
- Copa Nacional segue experimental; nenhuma expansão esportiva nesta correção. Próxima 0.1.1.200 (versionCode 201): verificar CI, testar a leitura em Android e retomar validação da Copa antes do Mineiro.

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

## Copa Nacional — economia e consulta (0.1.1.193)

- A liquidação compartilhada de partidas credita cotas de participação uma vez na primeira partida disputada da fase, tanto ao usuário quanto à CPU. Cotas oficiais CBF 04/02/2026: fase 1 R$ 400 mil; fases 2–4 Série B R$ 1,38/1,53/1,68 mi e demais R$ 830/950 mil/1,07 mi; fase 5 R$ 2 mi, oitavas R$ 3 mi, quartas R$ 4 mi, semifinal R$ 9 mi; final R$ 78 mi campeão ou R$ 34 mi vice, inclusive pênaltis. Sem novo crédito anual. Divisão corrente da carreira determina a categoria. Se a classificação provisória colocar B na primeira fase, aplica-se a cota única de R$ 400 mil. Jogos já registrados em saves experimentais antigos não são reliquidados; fases já iniciadas não recebem cota retroativa. Os valores de 2026 são reutilizados provisoriamente depois de 2026.
- REC arts. 26–32 e 38: bilheteria líquida 60/40 nas fases 1–4, 100% mandante nas fases 5–8 e zero aos clubes na final. Usa capacidade do estádio e demanda existentes, piso R$ 30 (meia R$ 15), hipótese de 20% de meias e 20% de descontos sobre receita bruta; não corresponde à contabilidade real do RGC. Direitos comerciais centralizados; não duplica TV/patrocínio regular nem estima contratos de mídia adicionais. Não contabiliza receitas comerciais de estádio nesta Copa, custos de viagem subsidiados ou estádio alternativo; não altera orçamento de transferências diretamente. Bônus contratuais por vitória permanecem no caminho compartilhado.
- Tela experimental acessível na classificação somente se a Copa estiver carregada: nove fases, jogos por confronto/perna, datas, placares e pênaltis, campeão, histórico dos últimos dez anos e fase alcançada pelo clube atual. Meta esportiva fictícia calculada pelo ranking congelado e fase de entrada, exibida com status de atingimento; não modifica confiança ou demissão da diretoria. As vagas continentais de campeão e vice são apenas referência (art. 4: grupos e preliminar, condicionadas a disputar a Série A do ano seguinte, com regras de redistribuição); alocação efetiva adiada até integração continental. Histórico utiliza faixas de eliminação, não classificação oficial. Não modifica esquema de save nem catálogo ativo.
- Fontes: https://www.cbf.com.br/futebol-brasileiro/noticias/noticias-copa-brasil-masculino/a/cbf-divulga-cotas-da-copa-do-brasil-2026-a-mais-democratica-da-historia e https://stcbfsiteprdimgbrs.blob.core.windows.net/img-site/cdn/REC_Copa_do_Brasil_2026_66989a5426.pdf .
- Testes Dart novos de cotas, pênaltis, bilheteria, caixa dos dois clubes, repetição, ida/volta e histórico. Não executados: ambiente sem Flutter/Dart; análise, APK, interface e temporadas completas pendentes. Próxima 0.1.1.194 (versionCode 195): recuperação/reserva de calendário, validação esportiva e financeira longitudinal, objetivos efetivos, estádio da final e critérios de ativação. Não iniciar Mineiro até estabilizar a Copa.

## Copa Nacional — integração interna de carreira (0.1.1.192)

- `NationalCupCareerEngine` inicializa uma Copa apenas pela opção interna `CareerFactory.create(experimentalNationalCup: true)`, requerendo universo já carregado suficiente (Mundo amplo em 2026). Seletores, presets normais, catálogo ativo e saves anteriores permanecem inalterados. Ranking provisório usa reputação e ID permanente; vagas especiais priorizam resultados C/D da temporada anterior e completam pelo ranking. Não cria clubes, atletas ou técnicos. Não equivale à classificação por federação/RNC oficial.
- `CompetitionSeasonState.nationalCupQualification` persiste vagas, ranking, semente e ano no JSON da carreira, sem alteração SQL. Campos ausentes permanecem compatíveis. Migração de IDs inclui o plano e indicador de campo neutro. O avanço diário e a conclusão de jogo do usuário já passam por `CompetitionSimulationEngine`, que agora chama a progressão da Copa. CPU utiliza o motor existente, protege jogos do usuário; fechamento anual exige todas as partidas e fases da Copa. Fases não são sorteadas novamente após o save. A virada regenera a qualificação e o calendário antes da contabilidade da nova temporada. Histórico anual registra campeão, vice e demais participantes por fase atingida (não ranking oficial); não liquida cotas ainda.
- A inserção de novas fases de ligas e Copa em carreira experimental respeita jogos já existentes e dois dias completos de descanso, com sete dias mínimos entre pernas de um confronto recém-gerado. Datas simuladas; inexistência de janela até 31/12 lança erro sem substituir partidas. Ainda não há reservas de janelas, recuperação de fase incompleta ou garantia de calendário em todas as combinações de temporadas.
- REC 2026 art. 25: zera amarelos na passagem das quartas para a semifinal; suspensões pendentes preservadas, inclusive após transferência. Final `neutralVenue` persistida, sem bônus de mando nos dois simuladores e sem renda do estádio mandante. Seleção do estádio físico, apresentação da final, pênaltis jogáveis, disciplina STJD e cotas/repartição da renda ainda pendem. A contabilidade genérica das partidas anteriores à final é provisória.
- CBF confirma 128 participantes, 157 partidas e seis vagas especiais desde 2027; distribuição provisória no jogo: 36 clubes na primeira fase, 84 na segunda (66 novos + 18 vencedores), 48 na terceira (6 novos + 42 vencedores); demais fases iguais a 2026. Sorteios das fases 1–4 posteriores a 2026 são provisórios; 2027 estreia preferencial em 06/01 e anos seguintes reutilizam o modelo até regulamentos verificados. Não representa o Anexo B oficial de 2027. Fontes: https://stcbfsiteprdimgbrs.blob.core.windows.net/img-site/cdn/REC_Copa_do_Brasil_2026_66989a5426.pdf ; https://www.cbf.com.br/futebol-brasileiro/noticias/campeonato-brasileiro/a/cbf-oficializa-calendario-do-futebol-profissional-masculino-de-2027 ; https://www.cbf.com.br/futebol-brasileiro/noticias/campeonato-brasileiro/a/cbf-conclui-maior-negociacao-de-direitos-da-historia-do-futebol-brasileiro .
- Testes Dart adicionados para save, CPU, proteção do usuário, disciplina, calendário, final neutra e duas temporadas sintéticas. Não executados: Flutter/Dart indisponíveis; APK e validação de interface pendentes. Sem novo log de CI. Próxima 0.1.1.193 (versionCode 194): cotas oficiais, bilheteria por fase, objetivos e telas, validar calendário e histórico; manter Copa indisponível publicamente até verificar a integração. Não avançar para Mineiro antes de concluir a Copa.

## Copa Nacional — motor esportivo 2026 (0.1.1.191 — histórico)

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

## Série D — ativação e virada C/D (0.1.1.189)

- Série D selecionável em novas carreiras (temporada-base 2026); obrigatória para clube D, incluída no Mundo amplo, opcional no Personalizado. Rápido/Equilibrado A/B/C não carregam D automaticamente; saves anteriores não ganham competições. A estimativa de desempenho pondera a D pelo tamanho maior.
- Calendário de 16 grupos, classificação inicial, eliminatórias, seis acessos, verificação das 610 partidas antes de fechar temporada. Tela de classificação com seletor de grupo/campanha e fase, resultados, campeão e acessos. Mercado CPU também roda nas rodadas de grupos da liga principal.
- Virada usa resultados completos das divisões e aplica trocas A/B, B/C e C/D sobre a composição anterior. Reposição de quatro reservas fictícias por ano em 2027 e 2028, materializadas com elenco e técnico apenas quando entram. Mantém 96 clubes na D e amplia a C para 24 e 28; grupos D conservam vagas dos sobreviventes e recebem ingressantes em ordem de ID. Não representa classificação estadual nem regionalização oficial; rotatividade integral da D pendente. A partir de 2028/29, mantém provisoriamente seis acessos/descensos.
- CBF confirma manutenção do formato C em 2027 e dois grupos de 14, ida e volta, em 2028: https://www.cbf.com.br/futebol-brasileiro/noticias/campeonato-brasileiro-serie-c/a/titulo-do-maringa-encerra-ultima-serie-c-com-20-clubes . Nesta versão, a C de 2028 ainda usa provisoriamente o formato de 2027 com 28 clubes, calendário comprimido; adaptar o motor de grupos e descensos antes de declarar regulamento concluído. Datas simuladas. Sem alteração de schema ou dependências.
- Testes Dart adicionados para criação, save, calendário, duas viradas e histórico. Flutter/Dart indisponíveis: análise, testes e APK não executados. Próxima 0.1.1.190 (versionCode 191): formato C 2028, validação de integração e preparação da Copa Nacional. Nenhum log novo anexado.

## Série D — administração e economia (0.1.1.188)

- `FinanceEngine.settlePlayedFixture` paga a cota de participação na primeira partida concluída de cada fase, para usuário e CPU. O lote de fixtures atualizado impede repetir pagamentos nas rodadas seguintes; a guarda de fixture persistida evita repetir jogo já salvo. Cotas da CBF 2026: 500 mil, 100 mil, 150 mil, 180 mil, 180 mil, 180 mil (playoffs), 180 mil (semifinal) e 300 mil (final); total programado R$ 65,56 milhões, sem o adicional de desfibrilador. Fonte: https://www.cbf.com.br/futebol-brasileiro/noticias/campeonato-brasileiro/serie-a/com-aumento-nas-cotas-de-participacao-cbf-realiza-conselho-tecnico-da-nova-serie-d . Pagamento na primeira partida é decisão do jogo, não cronograma oficial. Sem TV separada na D; patrocínio fictício de 12% da referência A em dez rodadas de grupos, sem duplicação nas eliminatórias. Salários iniciais e demais parâmetros já cadastrados preservados. Equilíbrio longitudinal ainda não medido.
- Fechamento anual persiste o resultado validado de 96 clubes e seis acessos em `competitionHistory`, sem segunda liquidação de cotas. Metas da diretoria: acesso, oitavas, passar da fase de grupos ou disputar a fase inicial; posição provisória por grupo/campanha e final pela classificação definitiva. Campos existentes de save e schema preservados.
- Oito reservas fictícias com IDs 157–164 em catálogo separado, fora do banco padrão de 156. `ReserveClubPool.prepare` materializa somente IDs selecionados explicitamente, com 24 atletas e um técnico por novo clube, preservando clubes já registrados e rejeitando IDs ativos/duplicados. Não é classificação estadual oficial, não representa a rotatividade anual completa da D e não altera automaticamente a composição de saves. Serve para preparar as quatro reposições líquidas em cada uma das duas expansões da C.
- D continua bloqueada no seletor. A virada C/D, grupos de temporadas seguintes, calendário global, telas e classificação estadual permanecem pendentes. Próxima 0.1.1.189 (versionCode 190): integrar a virada, geração e interface; validar CI antes de liberar. Testes Dart novos de cotas, patrocínio, histórico, metas e reservas; execução Flutter/Dart/APK pendente (SDK ausente). Sem novo log anexado.

## Série D — motor esportivo (0.1.1.187)

- Motor de fases `GroupKnockoutProgressionEngine`: 16 tabelas, 64 classificados, chaveamento B/C/D do Anexo B, quartas E01–E04 por campanha, semifinais F01/F02, playoffs F03/F04 e final G01. Mando da volta para melhores colocados na primeira fase e melhores campanhas nas demais. Classificação acumulada soma jogos mesmo contra eliminados; gols de pênaltis não contam. Desempate nos grupos com confronto direto agregado apenas entre dois empatados, cartões e sorteio determinístico. Mata-mata por agregado e pênaltis registrados; playoffs por pontos, saldo e vantagem da campanha anterior (interpretação operacional do art. 21, que remete à classificação final). Datas simuladas em intervalos de sete dias com prevenção de coincidência de datas no mesmo clube; não reproduzem a tabela real.
- O motor retorna classificação final por faixas de eliminação e seis promovidos como `CompetitionSeasonRecord`, sem persistir ou liquidar premiação automaticamente. `CompetitionStateEngine` reconstrói fases e `DivisionProgressionEngine.schedulePlayoffs` chama o gerador para D carregada; o seletor ainda bloqueia D. Partidas de uma fase incompleta não são recriadas; inconsistências bloqueiam o avanço. Não há migração de saves ou alteração SQL. Os 60 clubes jogáveis atuais permanecem intactos.
- `LowerDivisionTransitionPlan` valida expansão de C e manutenção de 96 clubes em D com IDs de reservas previamente cadastrados e qualificados: seis acessos, dois descensos e quatro reposições em 2026/2027; seis trocas em 2028 segundo os parâmetros da versão anterior. Não altera a virada efetiva e não substitui estaduais. O formato C ampliado, pool reserva, distribuição geográfica de novos grupos, integração de cotas, calendário completo e interface ainda pendem.
- Fonte: REC Série D 2026, arts. 6, 15–21, Anexo B (https://stcbfsiteprdimgbrs.blob.core.windows.net/img-site/cdn/REC_Brasileiro_Serie_D_2026_2def4ff8f2.pdf). Testes Dart adicionados para temporada sintética de 610 partidas, seis acessos, reserialização, pênaltis, campanha e reposição. Não executados: Flutter/Dart ausentes. Nenhum log novo anexado; workflow e SDK 36 preservados.
- Próxima 0.1.1.188 (versionCode 189): cotas por fase, objetivos, histórico persistido, preparação de clubes reservas e integração C/D; validar CI antes da ativação.

## Série D — fundação modular (0.1.1.186)

- Banco nacional: 156 clubes cadastrados, 60 ainda jogáveis. D usa IDs 061–156, 2.304 novos atletas e 96 técnicos fictícios. Total de 3.744 atletas de clubes e 28 livres no banco padrão. Semente própria preserva A/B/C e os livres. Bancos completos antigos de 20, 40 ou 60 clubes recebem os novos IDs sem substituir personalizações; saves não são expandidos.
- Regulamento de 2026: 96 participantes, 16 grupos de seis, 10 rodadas, 480 jogos iniciais; quatro classificados por grupo. 64, 32, 16, 8, 4 e 2 participantes nas fases eliminatórias; playoffs paralelos com quatro eliminados nas quartas. São 610 jogos ao todo e seis acessos. `GroupKnockoutRules` descreve os formatos e cotas, `GroupKnockoutScheduleEngine` gera apenas o calendário inicial e pares da segunda fase na ordem B01–B32. Datas são simuladas, não tabela oficial. O REC (arts. 13–21, anexo B) prevê pênaltis no mata-mata principal; art. 21 tem regra específica para playoffs, vantagem da melhor campanha após empate por pontos e saldo. Essa distinção está cadastrada, mas ainda não executada.
- Pacote opcional `brasileirao_serie_d_2026.tmpack` usa nomes com UF para distinguir homônimos; siglas adaptadas para evitar duplicatas. Sem escudos, atletas ou valores oficiais. Editor importa D isoladamente ou A+B+C+D, e restaura nomes genéricos de uma divisão preservando o restante do banco. Os dados econômicos de clubes e atletas são fictícios. Cotas por fase da CBF de março de 2026 são referências cadastradas, ainda sem pagamentos.
- Fontes: https://stcbfsiteprdimgbrs.blob.core.windows.net/img-site/cdn/REC_Brasileiro_Serie_D_2026_2def4ff8f2.pdf ; https://www.cbf.com.br/futebol-brasileiro/noticias/competicoes-ranking/a/cbf-divulga-grupos-da-serie-d-de-2026 ; https://www.cbf.com.br/futebol-brasileiro/noticias/undefined/capital-x-goiania/com-aumento-nas-cotas-de-participacao-cbf-realiza-conselho-tecnico-da-nova-serie-d .
- D permanece bloqueada para carreiras e para o gerador principal até integração de fases, classificação, pênaltis, calendário global, finanças, acesso C/D e reposição de participantes via estaduais ou regra provisória explícita. C continua com 20 clubes. Não há alteração de esquema dos saves, workflow ou dependências. SDK 36 preservado. Não há novo log de erro anexado.
- Testes Dart adicionados: calendário por grupos, 32 pares, regras e migração/importação. Testes existentes do banco atualizados sem mudar a expectativa de 60 clubes ativos. Flutter/Dart e APK não executados (SDK ausente). Validação local Python de dados, metadados, ícones e ZIP. Próxima 0.1.1.187 (versionCode 188): motor esportivo da D, critérios de classificação, integração das fases e planejamento de transição C/D; não ativar até a virada ser segura.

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

## Série C — integração esportiva (0.1.1.183)

- Novas carreiras com configuração explícita carregam as três divisões conectadas; a liga do usuário permanece completa. A API legada da A e saves existentes mantêm a composição original.
- A C usa 19 rodadas em turno único (190 jogos), oito classificados em dois quadrangulares de ida e volta (24 jogos), dois acessos por grupo e final de ida e volta (2 jogos). As tabelas dos grupos começam zeradas. Calendário total A/B/C: 950 jogos iniciais, 980 após fases adicionais. Geração por regras e IDs estáveis, sem substituir partidas existentes. Referência: regulamento CBF 2026 citado na fundação abaixo.
- Quatro clubes trocam de divisão entre B e C na virada, além das quatro trocas A/B. Até a Série D existir, a C mantém 20 clubes em todas as temporadas e não rebaixa seus dois últimos; a expansão oficial de 2027/2028 permanece informativa. Não são criados clubes extras.
- Final por agregado e mando de volta pela campanha acumulada. Empate agregado recebe desempate simulado determinístico provisório, exibido na classificação; ainda não há disputa de pênaltis jogável nem placar de pênaltis. Critérios adicionais de cartões e sorteio oficial, recuperação de jogos ausentes dos grupos/final, classificação final histórica e premiação específica por fase permanecem pendentes.
- Economia inicial fictícia da C: TV R$ 50–100 mil por rodada regular, patrocínios novos a 25% da referência A, prêmio regular R$ 250 mil–1,5 milhão após a conclusão das fases. Meta inicial de quadrangulares. Sem balanceamento medido; ajustar na próxima entrega.
- Testes de regressão incluem grupos, acesso B/C e duas viradas com placares sintéticos. Validação local de metadados, ícones e ZIP; não executados Flutter/Dart nem APK (SDK ausente). Próxima 0.1.1.184 (versionCode 185): integração administrativa e estabilidade da C, desempate/registro de final, auditoria do CI.

## Histórico: Série C — fundação (0.1.1.182)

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

## Histórico: Série B — fundação do banco e regulamento (0.1.1.178)

- Catálogo brasileiro com 40 IDs permanentes: Série A 001–020, Série B 021–040. Dados padrão fictícios, 24 jogadores por clube e 40 técnicos fictícios. O gerador da B usa uma semente separada para preservar os IDs originais da A e dos jogadores livres.
- `LeagueDivisionRules` descreve nível, destinos de acesso/rebaixamento e confrontos de playoff de forma independente dos participantes. Para 2026: dois acessos diretos, 3º x 6º e 4º x 5º em ida e volta, quatro rebaixamentos. Fonte: https://www.cbf.com.br/futebol-brasileiro/noticias/competicoes-ranking/a/brasileirao-serie-b-comeca-com-novo-formato (20/03/2026).
- Editor padrão navega entre divisões, importa a Série A, os nomes da B ou ambas. O pacote B contém somente nomes/siglas de clubes da temporada inicial de 2026; jogadores, técnicos, estádios e atributos permanecem fictícios ou personalizados. Não há escudos oficiais novos. Importação parcial aceita somente uma divisão completa e preserva a outra, os técnicos não substituídos e os jogadores livres. Importação conjunta mantém os elencos e livres já distribuídos na A.
- `upgradeStoredDefaultPack` amplia bancos padrão antigos de 20 para 40 clubes, preservando dados personalizados e resolvendo colisões de nomes/siglas nos novos clubes. Saves existentes não são expandidos nem migram de schema.
- A Série B aparece no seletor de ligas como **em preparação**; `activationPendingReason` bloqueia sua ativação esportiva até o motor de playoffs e movimentação entre divisões estar pronto. A Série A segue jogável nos mesmos presets. Não houve mudança no Match Engine, regras financeiras/transferências, SDK, workflow ou assinatura.
- Próxima entrega 0.1.1.179 (versionCode 180): calendário completo da B, seleção de clube jogável, motor de playoffs, troca de participantes entre A e B, comportamento explícito enquanto Série C não existir, testes de temporada e revisão das referências à divisão original. Finanças e metas específicas por divisão continuam para etapa seguinte; não ativar se impedirem uma carreira consistente.
- Validação desta entrega: testes Dart de fundação adicionados, versão e estrutura dos dados verificadas localmente; Flutter/Dart não disponíveis neste ambiente. Análise estática, suíte de testes e APK dependem do CI. Nenhum log de erro novo foi anexado.

## Histórico anterior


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
Antes de qualquer nova entrega, incremente a versão. Partindo deste handoff, a próxima normalmente será 0.1.1.200 com versionCode > 200.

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
