# Tática Manager 2 — Handoff para outra IA ou desenvolvedor

> Documento de entrada para continuar o projeto sem perder contexto, arquitetura ou regras de release.

## Projeto

- **Nome:** Tática Manager 2
- **Produto:** Tática Manager
- **Repositório oficial:** https://github.com/adriedsonlemoz/Tatica-Manager
- **Stack:** Flutter + Dart, Riverpod, SQLite (`sqflite`) e Flame para a representação 2D da partida
- **Release deste handoff:** `0.1.1.199`
- **Android versionCode:** `200`
- **Orientação:** somente retrato
- **Objetivo:** jogo de gestão de futebol com carreira de várias temporadas; a base possui 156 clubes cadastrados, todos selecionáveis nas novas carreiras, mas os sistemas devem permanecer preparados para múltiplas ligas, além de mercado, contratos, finanças, táticas, escalação e partida 2D.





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

## Estado histórico da release 0.1.1.177

O workflow Gerar APK 115 da versão 0.1.1.176 passou na análise estática sem problemas e aprovou 419 de 420 testes. A única falha foi `transfer_ui_structure_test.dart`, que proíbe `ScaffoldMessenger.of` no perfil do jogador. A confirmação da opção de compra de empréstimo foi extraída para `player_market_dialogs.dart`; o resultado usa `showGameNotice`, com sucesso ou falha conforme o retorno real do controlador. A compra continua condicionada à confirmação e usa o mesmo `TransferController.exerciseLoanOption`. O teste original foi preservado e ampliado com verificações da delegação e do aviso. Nenhuma alteração no motor, saves, SDK 36, assinatura, atualizador ou workflow.

Validação local: inspeção das condições do teste estrutural, sincronização de versão, verificação dos ícones e integridade do ZIP. Flutter/Dart indisponíveis neste ambiente; a nova versão ainda precisa passar na análise estática, testes e geração de APK no CI. Os 419 testes aprovados referem-se à versão anterior.

Próxima etapa: após aprovação do CI, expansão dos campeonatos em outro chat, na versão 0.1.1.178, versionCode 179. As pendências de mercado da 0.1.1.175 permanecem; testes integrados aprovados na versão anterior não substituem balanceamento em uso real.

## Histórico da release 0.1.1.176

Correção pontual do workflow Gerar APK 114: `flutter analyze --no-pub` encerrou com código 1 por seis ocorrências de `curly_braces_in_flow_control_structures` em quatro arquivos Dart. Foram adicionadas as chaves aos blocos condicionais, sem modificar condições, retornos, exceções ou valores. Regras de mercado, contratos, finanças, saves, SDK 36, assinatura, atualizador e workflow preservados.

Validação local: comparação textual das alterações, metadados e integridade dos ícones e do ZIP. Flutter/Dart indisponíveis neste ambiente; análise estática completa, testes Dart (incluindo cinco temporadas) e geração dos APKs ainda precisam passar no CI.

Planejamento histórico da 0.1.1.176: expansão dos campeonatos após aprovação do CI. A 0.1.1.177 foi necessária para corrigir o teste do workflow 115. As pendências de mercado da 0.1.1.175 permanecem.

## Histórico da release 0.1.1.175

Auditoria de encerramento da fase de transferências: compras facultativas da CPU no vencimento passam a preservar três folhas dos pré-contratos e consultar a folha recalculada após outras movimentações do dia. A reposição de entressafra também desconta essa margem. Teste integrado ampliado para cinco campeonatos (2026–2030, 1.900 partidas previstas), com registros de compras CPU, pré-contratos, empréstimos, proteção de vagas, unicidade de vínculos/parcelas, conservação salarial e conciliação contábil. Teste de regressão da opção CPU e atualização da expectativa obsoleta de três notas de release. Sem execução Dart/Flutter neste ambiente; não afirmar que o balanceamento foi aprovado. Sem alteração de schema, recursos, regras de janela ou Gemini.

Planejamento original da 0.1.1.175: expansão dos campeonatos após aprovação do CI. A 0.1.1.176 foi usada para corrigir o workflow 114; a 0.1.1.177 corrigiu o teste do workflow 115; expansão prevista a partir da 0.1.1.178, versionCode 179, após aprovação do CI. Pendências do mercado: multas rescisórias automáticas, negociação personalizada de cláusulas e contrapropostas de empréstimo, comissões próprias de empréstimos, trilha permanente de retornos/conversões e balanceamento confirmado.

## Histórico da release 0.1.1.174

Central de transferências com cabeçalho compacto, janela visível e painel financeiro separado, consultando caixa, reservas, orçamento, folha, pré-contratos e vagas no motor existente. Busca dentro da lista, mantida ao trocar de aba, filtros avançados e por posição, ordenação por qualidade (padrão existente), nome ou idade, contagem e limpeza de filtros. Histórico com controles roláveis; contratos com busca por nome/posição, ordenação por vencimento/nome/salário e filtro de vencimento pelos indicadores existentes, sem barra duplicada. Áreas seguras nas telas e folhas modais do mercado. Oculta ação de contraproposta de empréstimo que não executava negociação; não implementa nova regra. Sem alterações no motor financeiro, regras de transferências, saves, recursos, workflow ou Gemini. Testes estruturais adicionados, ainda não executados no Flutter; validação visual em dispositivo e balanceamento multitemporada pendentes.

Próxima: 0.1.1.175, versionCode 176 — auditoria final, correções e testes integrados; expansão dos campeonatos somente em outro chat após estabilização.

## Histórico da release 0.1.1.173

Histórico global consultável com busca por jogador, clube ou operação e filtro do próprio clube. Compras diretas da CPU após a rodada passam a gerar registros concluídos persistentes, deduplicados pelo ID da notícia, sem novos débitos ou reservas. Negociações novas registram nome do atleta e data efetiva da conclusão; registros legados usam a data da proposta explicitamente identificada. Pré-contratos são exibidos pelo início previsto; compras CPU antigas aparecem quando a notícia ainda está disponível. Observação pode ser encerrada e relatórios completos deixam de acumular dias; contraproposta gerada na tentativa de execução recebe novo prazo de cinco dias. Não há reconstrução de negócios antigos apagados, nem trilha independente de retornos e conversões de empréstimo ou reposições automáticas de entressafra. Três testes Dart adicionados, ainda não executados. Sem mudança do schema SQLite. Gemini adiado.

Próxima: 0.1.1.174, versionCode 175 — reformulação da interface de transferências e contratos; 175 auditoria e testes. Expansão dos campeonatos em outro chat.

## Histórico da release 0.1.1.172

Contratos novos e renovados registram luvas totais, comissão de 5% incluída, cláusula de referência de saída (duas vezes o valor de mercado na assinatura, limitada a R$ 1 bilhão) e bônus por vitória de 1% do salário mensal por participante não emprestado. Agências fictícias estáveis por ID do atleta. A cláusula limita a exigência de preço da CPU, sem liberar automaticamente o atleta nem remover as proteções esportivas. Transferências permanentes centralizam o débito das luvas no motor; a CPU paga duas folhas nas compras diretas e novas propostas permanentes ao usuário, respeitando caixa e reservas. Pacotes negociados de valor zero continuam válidos. Compras de empréstimos não geram taxa nova. Pré-contratos preservam comissão e luvas já pagas, termos novos definidos na ativação. Contratos legados ativos não recebem encargos retroativos; JSON compatível sem migração SQLite. Bônus lançado em folha no caixa de ambos os clubes conforme participantes e resultado, com proteção de partida já registrada; não incluído nas projeções fixas. Três testes Dart adicionados, não executados por falta do SDK. Multas de rescisão unilateral, negociação personalizada das cláusulas, comissão específica em empréstimos e revisão do balanceamento continuam pendentes.

Próxima: 0.1.1.173, versionCode 174 — histórico global, olheiros e negociações; 174 interface; 175 auditoria e testes. Expansão dos campeonatos somente em outro chat após estabilização.

## Histórico da release 0.1.1.171

Empréstimos CPU–CPU com opção ou obrigação de compra, usando a mesma execução de empréstimos e parcelas; revisão nos dias 8 e 22 das janelas, até um negócio por revisão e dois por receptor por temporada. Atletas de até 28 anos, excedentes e úteis ao receptor, com proteção de posições, vagas, pré-contratos e caixa reservado. Taxa de um salário, 75% da folha no receptor, cláusula pelo valor de mercado; obrigação apenas se houver carência numérica e capacidade financeira, senão opção. Histórico persistido; central do usuário filtra negócios de terceiros, noticiados no arquivo da carreira. Pré-contratos consideram interesse no destino e registram comissão de 5% dentro do pacote de duas folhas já cobrado (sem débito adicional), legado assume zero. Relatório completo mostra estatísticas atuais, nota, jogos aptos sem atuar e estimativa de interesse; painel rolável. Quatro testes de regressão adicionados, não executados por ausência de Flutter/Dart. Sem alteração de schema SQLite. Empresários com identidade própria, comissões nas demais operações, histórico global navegável e reforma geral da interface continuam pendentes. Gemini adiado.

Próxima: histórico global e interface de mercado, comissões nas demais operações; validar CI e múltiplas temporadas.

## Histórico da release 0.1.1.170

Correção dos nove lints do workflow 111; valor de mercado revisto a cada cinco participações conforme notas recentes (−2,5% a +3,5%) e na virada conforme evolução técnica, idade e potencial. Contador de jogos aptos sem atuar persistido no JSON, padrão zero em saves antigos, reinício ao atuar, mudar de clube ou iniciar temporada. Após cinco jogos sinaliza busca por espaço no perfil; peso adicional nas vendas CPU, sem remover proteções esportivas. Interesse de transferência permanente considera diferença de reputação, moral, listagem e oportunidades; salário mínimo pode subir em destinos menos desejados. CPU usa o mesmo piso ao buscar alvos de outros clubes e ao gerar propostas ao usuário. Não modifica dinheiro, salários vigentes, cláusulas assinadas nem o schema SQLite. Quatro testes Dart adicionados, ainda não executados. Empréstimos CPU-CPU com cláusulas, comportamento em pré-contratos, empresários, olheiros e interface ampla continuam pendentes. Gemini adiado.

Próxima: empréstimos CPU-CPU com cláusulas e empresários/olheiros; validar CI e múltiplas temporadas.

## Histórico da release 0.1.1.169

Pré-contratos autônomos da CPU de julho a dezembro, inclusive em dias sem partida e na entressafra. O mesmo motor valida salários, luvas, vaga e caixa; somente despesas do clube do usuário entram no seu livro-caixa. Notícias registram acordos, inclusive perda futura de jogador do usuário. Planejamento projeta vencimentos, retornos, obrigações de compra e pré-contratos; não presume renovação ou exercício de opção. A CPU protege três salários mensais dos reforços já acordados nas decisões de compra, renovação e geração/revalidação de propostas; isso é margem de decisão, não débito antecipado. Carência numérica exige posição primária, prioridades sem candidatos viáveis permitem outras posições e o mercado reavalia utilidade antes da execução. Renovações priorizam carência, qualidade e potencial; venda de emprestado é bloqueada e veterano caro com reposição equivalente recebe maior prioridade de venda. Sem novo esquema de save. Limites provisórios: até dois pré-contratos CPU por revisão, dois por clube por temporada, uma assinatura por clube por revisão, revisão nos dias 1, 8, 15, 22 e 29. Cinco testes de regressão adicionados; Flutter/Dart, compilação e balanceamento multitemporada pendentes. Empréstimos CPU-CPU com cláusulas, comportamento e valorização aprofundados, empresários e interface ainda pendentes. Gemini adiado.

Próxima etapa: comportamento e valor de mercado, interesse em mudar de clube, revisão das cláusulas e empréstimos CPU-CPU. Validar CI e múltiplas temporadas.

## Histórico da release 0.1.1.168

Pré-contrato disponível ao usuário a partir de 1º de julho para atletas de outro clube com vínculo até dezembro, inclusive fora da janela. Salário e duração validados pelo motor contratual, luvas de dois salários pagas na assinatura (sem taxa ao clube), exigência de caixa livre para três folhas projetadas. Acordo persistido com histórico; ativa após expiração na virada do ano, sem segunda cobrança. Bloqueia transferências, empréstimos e renovações conflitantes; saves antigos sem acordos permanecem compatíveis. Vagas comprometidas incluem jogadores do elenco, cedidos com retorno possível e pré-contratos; obrigação válida não reserva retorno. Limite aplicado às compras, empréstimos, base e reposição CPU; reposição emergencial abaixo do mínimo jogável e acordos legados são honrados. CPU gera propostas ao usuário com opção de compra para atletas úteis de até 28 anos, e obrigação quando necessidade urgente, abordagem ambiciosa e capacidade financeira permitem; preço inicial igual ao valor de mercado. Revalidação da obrigação na aceitação e assinatura. Não gera ainda pré-contratos autônomos pela CPU nem empréstimos CPU-CPU com cláusulas. Em saves inconsistentes, acordo não ativável é cancelado sem estorno automático; não há remoção de vínculo vigente nem criação de dinheiro. Projeção salarial futura exibida no mercado, sem antecipar cobrança mensal no financeiro. Cinco testes Dart novos, não executados sem Flutter/Dart.

Próxima etapa: inteligência CPU, pré-contratos autônomos, avaliação salarial e planejamento por posição; depois comportamento e valor de mercado, interface e testes multitemporada. Gemini adiado.

## Histórico da release 0.1.1.167

Cláusulas de empréstimo: opção facultativa exercida pelo usuário no perfil antes do vencimento, sem reserva de compra até o exercício; obrigação de compra reserva caixa e verba desde a proposta e cria parcela persistente no ato da assinatura. Na maturidade o vínculo se torna definitivo, com dívida pendente se faltar caixa. A CPU avalia opção recebida na maturidade, mas ainda não gera propostas com cláusulas. Preço mínimo para cedente CPU: valor de mercado; salário definitivo fixado na proposta, contrato até o fim do segundo ano após a compra. Cláusulas acordadas podem ser executadas fora das janelas normais. Taxa, folha compartilhada e saves legados preservados, sem migração de schema. Cinco testes Dart adicionados, não executados neste ambiente sem SDK. Pré-contratos, reserva de vagas para retorno, geração de cláusulas pela CPU e balanceamento multitemporada pendentes. Gemini permanece adiado.

## Histórico da release 0.1.1.166

Empréstimos: salário contratual preservado, percentual do receptor persistido e folha efetiva recalculada a partir dos vínculos a cada estado/carregamento. Saves anteriores assumem 100% no receptor. Taxa única compromete caixa e verba nas propostas abertas e movimenta os dois clubes na conclusão, com lançamento no livro-caixa do usuário. A Central permite pedir empréstimos de atletas elegíveis, escolher participação salarial e prazo dentro do contrato; CPU pode oferecer 75% e analisa excedentes. A CPU cedente exige 50% ou taxa equivalente a dois salários nas propostas do usuário. Sem retroatividade e sem nova tabela de banco. Testes Dart adicionados, não executados por falta do SDK no ambiente. Opção/obrigação de compra, pré-contratos, capacidade futura após retorno e balanceamento seguem pendentes.

## Histórico da release 0.1.1.165

Primeira etapa da reforma do mercado: validade de cinco dias para respostas e acordos, encerramento de propostas ao fechar a janela ou mudar o vínculo, IDs únicos por tentativa, revalidação de caixa e orçamento reservado, teto esportivo/financeiro da CPU, proteção de alvos em negociação e conclusão de empréstimos com validação do prazo e caixa. Sem mudança de schema. Flutter/Android e balanceamento de múltiplas temporadas pendentes.

Próxima etapa: opções/obrigações de compra e pré-contratos; depois cláusulas, histórico permanente e UI. Não iniciar Gemini antes de estabilizar o motor local.

## Estado funcional da release 0.1.1.164

Correções da virada: parcelas liquidadas em 1º de janeiro pertencem ao ano da data de pagamento; orçamentos são conciliados após partidas e na inicialização da nova temporada. Última partida simulada pela CPU pode fechar a temporada sem perder receitas nem cobrar o dia duas vezes. Teste integrado de duas temporadas (760 jogos no motor real, mercado CPU, despesas diárias, parcelas, premiações e serialização) verifica conciliação do livro-caixa e limites de orçamento. Testes Flutter ainda pendentes; não há afirmação de balanceamento comprovado, nem mudanças retroativas ou de schema.

## Estado funcional da release 0.1.1.163

Parcelas de transferência são deduplicadas por ID, priorizando registros já pagos. Vencimentos válidos são processados por data e ID; parcelas sem caixa permanecem pendentes (outras parcelas disponíveis podem ser pagas). Valores não positivos, IDs vazios e pagamentos ao próprio clube não movimentam caixa. Reservas, previsão e entressafra usam a mesma deduplicação. Transferências para o próprio clube são rejeitadas. Sem ajuste retroativo de saldos; registros conflitantes com o mesmo ID mantêm o primeiro, salvo se houver registro pago. Testes Flutter pendentes.

## Estado funcional da release 0.1.1.162

Patrocínios: cotas inteiras por rodada, sem duplicação de categorias ativas; bônus segue G4/5º–10º, conforme texto das novas propostas. Previsão de 30 dias: média recente de receitas recorrentes (inclui meses vazios após o primeiro registro), folha e custo operacional atuais por dia e parcelas de saída vencidas ou a vencer. Vendas, prêmios, obras e luvas não são tratados como recorrentes; recebíveis de transferências não são antecipados. Estimativa não garante receitas, não prevê calendário de partidas ou despesas extraordinárias futuras. Sem alteração do schema ou retroatividade. Testes Flutter pendentes.

## Estado funcional da release 0.1.1.161

Custos operacionais do estádio passam de cobrança por rodada para competência diária do custo mensal, inclusive na entressafra, para usuário e CPU. Demanda por ingressos muito caros deixa de ter piso artificial de 52%, evitando maximizar bilheteria apenas com preço extremo. Sem retroatividade ou alteração do schema; calibragem integral de múltiplas temporadas e Flutter pendentes.

## Estado funcional da release 0.1.1.160

Corrige o lint do workflow 109. Estacionamento e museu creditados em jogos em casa, inclusive em competições adicionais, com lançamentos distintos na categoria estádio. Testes adicionados, pendentes no Flutter.

## Estado funcional da release 0.1.1.159

Revisão semanal da CPU quando o caixa livre fica abaixo de três folhas mensais: lista até um excedente por revisão, com teto de três listados e proteção do elenco mínimo, posições, atletas-chave, emprestados e negociações abertas. Recrutamento dá preferência moderada a listados e exclui emprestados. Nenhum crédito ou redução salarial artificial; a venda depende do mercado. Testes de regressão e exercício contábil isolado de 24 meses adicionados, ainda não executados no Flutter.

## Estado funcional da release 0.1.1.158

Corrige os dois lints do workflow 108. Renovações da CPU preservam três folhas mensais após as luvas e compromissos; atletas emprestados não são renovados pelo clube receptor. Concilia diariamente a verba de transferências de todos os clubes com o caixa livre, preservando a parcela já reservada para propostas abertas. Sem alterar saldo, obrigações, schema ou motor de partidas. Testes de regressão adicionados; Flutter/Android ainda pendentes.

## Estado funcional da release 0.1.1.157

Base comunitária experimental Brasileirão 2026 integrada como opção explícita no editor padrão (20 clubes, 480 atletas, atributos e valores simulados, sem escudos reais ou técnicos reais). Mantém banco fictício original e saves existentes; exige confirmação e salvar. Músicas OGG reduzidas, 15 locuções em OGG mono, ícone de interface 512 px, artes-fonte e efeitos de campo WAV preservados. Conciliação diária de verbas departamentais com caixa livre; reduz limites proporcionalmente sem cancelar obrigações nem repor verbas automaticamente. Flutter/Android ainda pendentes.

## Estado funcional da release 0.1.1.156

Premiação simulada da Série A na virada da temporada (R$ 2 a 12 milhões por posição, para os 20 clubes); TV por partida principal entre R$ 250 e 500 mil conforme torcida e classificação. Prêmios entram no caixa, não na verba de transferências, e são excluídos da previsão mensal de receitas. Alerta de caixa livre negativo no avanço diário, no máximo uma vez por clube/mês. Sem alteração de schema ou retroatividade; valores de jogo, não oficiais. Testes Flutter pendentes.

## Estado funcional da release 0.1.1.155

Virada de temporada: salários dos dias saltados, vencimentos de parcelas e retorno de empréstimos são processados. Reposição normal da CPU exige luvas e três folhas mensais de reserva; o clube do usuário não recebe reforços normais automáticos. Exceção emergencial de elenco mínimo 16 e goleiro (até 30 atletas), sem luvas e com salário de R$ 2.000/mês. Verba de transferências limitada ao caixa menos parcelas. Sem retroatividade ou novo schema.

## Estado funcional da release 0.1.1.154

Mercado CPU e obras respeitam caixa reservado para parcelas e propostas; orçamentos exibem limites efetivos sujeitos ao caixa compartilhado. Não há desconto retroativo nem mudança de schema. A conciliação acumulada e as consequências de insolvência continuam pendentes.

## Estado funcional da release 0.1.1.153

A 0.1.1.153 cobra salários diariamente no avanço do calendário, proporcional aos dias do mês, para todos os clubes, sem retroatividade. Reservas de caixa consideram parcelas não pagas e propostas abertas pelo valor integral; compras e renovações revalidam o caixa na conclusão. A reserva é lógica, não uma conta separada. Intervalo saltado entre temporadas, mercado automático CPU e conciliação departamental ainda precisam de revisão.

## Estado funcional da release 0.1.1.152

Artifacts separados por ABI e reunidos apenas no job de publicação. FinanceEngine.settlePlayedFixture aplica as regras existentes a ambos os clubes em jogos novos, nos fluxos ao vivo e de calendário CPU; somente os lançamentos do clube acompanhado entram no livro-caixa atual. Não recalcula jogos antigos. Salários ainda por rodada, sem alteração de schema ou do motor de partida. Testes Flutter e CI pendentes.

## Estado funcional da release 0.1.1.151

Workflow 105 parou no setup-android v3 por tentar instalar o pacote obsoleto `tools`. Removida essa ação; `tool/setup_android_sdk.sh` usa as ferramentas existentes do runner e valida Android 36 e Build Tools 36.0.0, instalando componentes ausentes. Testes de layout sincronizados com a versão anterior. Compilação real pendente no CI.

## Estado funcional da release 0.1.1.150

Ajustes de legibilidade em Mais e Configurações, cinco atalhos na Home, aproveitamento da altura na Escalação e menor margem inferior no Elenco. O workflow 104 falhou por `sdkmanager: command not found`; a configuração explícita do Android SDK foi adicionada antes da instalação da plataforma 36. O novo CI e o layout ainda precisam ser testados em execução. Motor, saves e importação preservados.

## Estado funcional da release 0.1.1.149

Nova identidade `alsistemas.taticamanager`, SDK 36, quatro APKs com mesmo versionCode, central de atualização e GitHub Releases. Leia `docs/DISTRIBUICAO_ANDROID.md` antes de mexer no CI ou updater.

## Estado funcional da release 0.1.1.148

- **Locução oficial sem fallback:** os 15 eventos de voz usam somente assets WAV oficiais; o fallback para `flutter_tts` foi removido.
- **Compatibilidade de áudio:** todas as locuções oficiais estão em PCM 16-bit, 48 kHz, estéreo.
- **Regra de segurança:** falha de asset não chama a voz sintética do aparelho; o evento fica sem locução.

## Correção do Build 100

- O workflow 100 chegou aos testes com análise estática concluída e registrou 344 testes aprovados e 1 falha.
- A falha estava em `test/app_info_test.dart`: a tela Sobre / Novidades exige exatamente três releases recentes, mas `AppInfo.recentReleases` continha quatro após a inclusão da locução oficial.
- `AppInfo.recentReleases` volta a manter exatamente três entradas: 0.1.1.147, 0.1.1.146 e 0.1.1.145.
- Nenhum asset de voz ou efeito da partida foi removido; a correção é restrita a metadados/histórico recente e versionamento.

Consulte `docs/RELEASE_0.1.1.147.md`.

## Estado funcional da release 0.1.1.146

## Locução oficial da partida

- A camada de narração usa 15 assets WAV em `assets/audio/voice/`, todos derivados dos áudios enviados pelo usuário e normalizados para reprodução consistente.
- Eventos importantes usam voz pré-gravada em `just_audio`; o TTS do Android fica apenas como fallback quando um asset falha.
- Gol do mandante e gol do visitante usam falas diferentes de acordo com o lado real do evento; isso é resolvido na camada de áudio e não altera o Match Engine.
- Finalização comum deixou de depender de fala dinâmica; os sons de campo continuam cobrindo o lance sem misturar uma segunda voz artificial.
- Ambiente, efeitos `*_field.wav`, personalização de sons, áudio limpo, volumes e playlist do menu permanecem preservados.

Consulte `docs/RELEASE_0.1.1.146.md`.

## Estado funcional da release 0.1.1.145

## Áudio de partida renovado

- O ambiente da partida usa `stadium_ambience_field.wav`, derivado do clipe fornecido pelo usuário e preparado para loop com filtragem leve de extremos de frequência.
- Chute, trave, defesa, gol e pênalti defendido apontam para os novos assets `*_field.wav`; os demais eventos mantêm os efeitos anteriores por segurança.
- A camada de áudio continua independente do Match Engine. O ambiente usa 16% do volume efetivo da partida e sofre ducking durante eventos importantes.
- Os clipes que não ofereceram separação confiável não foram ligados ao runtime, evitando efeitos incorretos ou fora de sincronia.
- Personalização de sons, áudio limpo, TTS e playlist de menu continuam preservados.

Consulte `docs/RELEASE_0.1.1.145.md`.

## Estado funcional da release 0.1.1.144

## Elenco organizado e menu ajustado

- O Elenco agrupa os jogadores por goleiros, defensores, meio-campistas e atacantes dentro da mesma tabela e mantém busca, filtros e acesso ao perfil.
- A segunda linha de cada atleta usa `Player.age` e um estado derivado somente de dados existentes; a posição permanece apenas na coluna POS.
- Lesão e suspensão têm prioridade sobre condição, fadiga e moral e recebem fundo, contorno, cor e texto de atenção sem aumentar a altura da linha.
- O resumo do clube fica menor sem perder identidade, temporada, reputação, saldo e orçamento; POS, GER e Cartões permanecem visíveis.
- A tela Mais reduz somente o padding inferior após Configurações, sem criar opções e sem desfazer a compactação da release anterior.
- Não foram alterados modelos persistidos, regras de disponibilidade, Match Engine, recompensas, finanças ou detalhes do perfil do jogador.

Consulte `docs/RELEASE_0.1.1.144.md`.

## Estado funcional da release 0.1.1.143

## Polimento visual orientado por vídeo

- A transmissão usa a altura disponível para a narração, mas preserva a redução proporcional em aparelhos baixos e continua sem rolagem.
- O placar prioriza `FIM DE JOGO` sobre o estado genérico de pausa; os controles sem função somem no encerramento e o histórico de narração permanece acessível antes do resumo.
- As etiquetas dos jogadores mantêm uma margem visual maior no cálculo de colisão, sem alterar posições ou movimento.
- A disciplina do perfil usa uma grade 2×2; prioridades do Auxiliar têm altura natural; e o menu Mais usa itens compactos com área de toque Material.
- Match Engine, resultados, regras de PM, saves, finanças e Home não foram alterados.

Consulte `docs/RELEASE_0.1.1.143.md`.

## Estado funcional da release 0.1.1.142

## Correção do analyzer do polimento

- O workflow 95 validou metadados e dependências, mas parou no `flutter analyze` com três causas.
- O estado temporário do Avançar Dia agora usa `NotifierProvider`, seguindo a API atual e os controladores existentes.
- `showGameNotice` recebe import explícito em `home_screen.dart`.
- O teste da apresentação da carreira teve o parêntese excedente removido.
- Não houve mudança funcional nos recursos entregues pela 0.1.1.141.

Consulte `docs/RELEASE_0.1.1.142.md`.

## Estado funcional da release 0.1.1.141

## Polimento visual e avisos globais

- `GlobalNoticeHost` fica acima do Navigator, centraliza avisos de qualquer tela e faz recompensas preemptarem mensagens comuns sem descartá-las.
- A hierarquia tipográfica foi explicitada em `AppTheme`; textos estáticos menores que 10 px foram eliminados e componentes compartilhados receberam maior legibilidade.
- O Avançar Dia usa bloqueio contra toques repetidos e duração mínima visível de 1,5 segundo; a duplicação sonora do observador de navegação foi removida.
- Dia de Jogo usa `LayoutBuilder`, coluna fixa e grade não rolável; o modo compacto reduz detalhes sem esconder ações obrigatórias.
- `CareerEvent.read` é persistido. Saves anteriores tratam notícias antigas como lidas, evitando criar centenas de pendências depois da migração.
- A apresentação inicial da carreira usa o tema azul-grafite, conteúdo centralizado, escudo antes do técnico e mantém o gatilho de exibição única existente.
- Match Engine, regras de resultado, valores de PM e finanças dos clubes não foram alterados.

Consulte `docs/RELEASE_0.1.1.141.md`.

## Estado funcional da release 0.1.1.140

## Correção do teste de recompensas

- O workflow 93 confirmou o `flutter analyze` sem problemas e executou a suíte de testes.
- A única falha estava no próprio cenário do teste de derrota: ele reutilizava o progresso global de 10 partidas, mas não carregava o ID permanente `matches-global:10` concedido no cálculo anterior.
- O teste agora reproduz o estado real persistido no SQLite; a derrota concede somente os 5 PM de conclusão e zera a sequência.
- Nenhuma regra ou implementação de produção foi alterada.

Consulte `docs/RELEASE_0.1.1.140.md`.

## Estado funcional da release 0.1.1.139

## Correção do provider de recompensas

- O workflow 92 chegou ao analyzer e encontrou somente `return_of_invalid_type_from_closure` em `providers.dart`.
- A checagem `careers is RewardRepository` continua protegendo o caminho, mas o retorno agora usa a conversão explícita exigida pelo analyzer.
- O repositório SQLite compartilhado continua sendo usado em produção e `MemoryRewardRepository` permanece como fallback para testes que sobrescrevem apenas `CareerRepository`.
- Não houve mudança em regras, valores, persistência, IDs, interface ou integração financeira do PM.

Consulte `docs/RELEASE_0.1.1.139.md`.

## Estado funcional da release 0.1.1.138

## Recompensas globais do Manager

- `RewardController` é a única entrada de estado para recompensas; telas apenas consultam a carteira e solicitam ações ao controlador.
- `SqliteCareerRepository` implementa `RewardRepository` e usa a versão 5 do banco, com carteira, eventos idempotentes, transações, progresso global e sequência por carreira em tabelas fora do payload dos saves.
- `LiveMatchController.finishMatch` e `GameController.advanceSeason` gravam carreira e recompensa na mesma transação SQLite. A chave de partida é `match:<careerId>:<fixtureId>`; a de temporada é `season:<careerId>:<season>`.
- `RewardRules` centraliza todos os valores. Partidas competitivas pagam base e resultado; sequências e marcos usam IDs permanentes. Empate e derrota zeram a sequência.
- A Home e a Central de Carreiras mostram somente um chip compacto de saldo. A tela Recompensas reúne carteira, desafios e histórico; o pós-jogo detalha cada crédito.
- Objetivos são premiados apenas no encerramento real da temporada, quando a posição final atende à meta persistida da diretoria, e geram a notificação “Objetivo concluído”.
- PM não participa de `Club`, `FinanceEngine`, orçamento de transferências ou salários. Excluir uma carreira não apaga carteira nem histórico.
- Copas, promoções, conquistas especiais e compras não têm gatilhos ativos enquanto o jogo não oferecer suas condições ou conteúdos reais.
- A migração começa com carteira zero e não reconstrói PM retroativo a partir de partidas antigas, pois elas não tinham eventos idempotentes de recompensa.

Consulte `docs/RELEASE_0.1.1.138.md`.

## Estado funcional da release 0.1.1.137

## Correção dos rótulos do auxiliar

- O workflow 90 apontou quatro `undefined_getter` apenas na apresentação dos rótulos da nova tela.
- `TechnicalAssistantScreen` agora importa diretamente `formation.dart` e `tactic.dart`, disponibilizando `FormationTypeX`, `MentalityX`, `PressingX` e `MatchTempoX` ao analyzer.
- A correção não altera recomendações, treino, escalação, tática nem Match Engine.

Consulte `docs/RELEASE_0.1.1.137.md`.

## Estado funcional da release 0.1.1.136

## Auxiliar técnico e treino assistido

- `TechnicalAssistantEngine` gera um relatório determinístico usando condição, fadiga, lesões, disciplina por competição, potencial, calendário, adversário e força setorial real.
- A recomendação escolhe treino, formação, titulares disponíveis e uma combinação dos cinco parâmetros existentes de `Tactic`.
- A tela `TechnicalAssistantScreen` fica acessível em Mais e pela ação da tela de Táticas; mostra prontidão, alertas e permite aplicar tudo somente após comando do usuário.
- `TrainingPlan` persiste foco, intensidade e gestão automática. O modo automático recalcula a carga no avanço diário; o modo manual preserva a decisão do usuário.
- `TrainingEngine` integra o plano à recuperação, fadiga e moral sem criar outro Match Engine ou definir resultados.
- O schema da carreira sobe para 16; saves antigos recebem por padrão plano equilibrado com gestão automática.
- O workflow 89 teve analyzer limpo e 314 testes aprovados; a única falha era um teste estrutural que ainda procurava o cabeçalho removido de inelegíveis. A expectativa agora valida a explicação individual de indisponibilidade.

Consulte `docs/RELEASE_0.1.1.136.md`.

## Estado funcional da release 0.1.1.135

## Transmissão legível e disciplina integrada

- A tela da partida mantém placar, campo, timeline, comandos, estatísticas e narração visíveis sem rolagem; `FittedBox.scaleDown` adapta o conjunto à altura disponível.
- O campo usa movimento ambiente discreto, separação contra aglomerações e etiquetas contextuais; ao pausar, todas as identificações voltam a aparecer.
- A bola parada não oscila artificialmente, a câmera reenquadra lances importantes e os eventos sobre o campo ocupam menos área.
- Cartões e suspensões por competição aparecem na Escalação, no Elenco e no perfil; estatísticas ao vivo separam cartões do mandante e visitante.
- Modais da transmissão usam o fundo azul-grafite do aplicativo.
- Nenhuma probabilidade, resultado ou regra do Match Engine foi alterada nesta release.

Consulte `docs/RELEASE_0.1.1.135.md`.

## Estado funcional da release 0.1.1.134

## Correção do analyzer do campo dinâmico

- O log 87 encontrou apenas `prefer_null_aware_operators` em `match_pitch_game.dart` e interrompeu o workflow antes dos testes e do APK.
- O renderer agora encaminha diretamente `_possessionHome`, que já é anulável, sem mudar o comportamento da movimentação por fases.
- As cinco melhorias do campo da 0.1.1.133 permanecem intactas.

Consulte `docs/RELEASE_0.1.1.134.md`.

## Estado funcional da release 0.1.1.133

## Campo ao vivo mais dinâmico

- `MatchPitchFormation` transforma os slots reais de `FormationCatalog` para mandante e visitante; `LiveMatchSession` preserva as duas formações usadas pelo Match Engine.
- `LiveMatchStatistics` estabiliza a posse visível com a estatística oficial da partida e converge exatamente ao valor final no minuto 90.
- `MatchPlayerMotion.phaseShape` desloca os setores como blocos conforme bola e posse, preservando distâncias e posições escolhidas.
- Etiquetas passivas ficam menores; jogador ativo e participantes do lance recebem prioridade sem permitir sobreposição.
- Bola, áreas e gols ganharam contraste e escala, enquanto `MatchPitchCameraState` aproxima suavemente somente lances importantes e replay.
- Flame continua apenas representando os eventos já calculados; nenhuma probabilidade ou resultado foi movido para o renderer.

Consulte `docs/RELEASE_0.1.1.133.md`.

## Estado funcional da release 0.1.1.132

## Correção do teste da simulação CPU

- O log 85 confirmou `flutter analyze` limpo e 306 testes aprovados antes de uma única falha estrutural.
- `live_match_broadcast_upgrade_test.dart` deixa de exigir `BackgroundFixtureResolver.resolve`, comportamento substituído pela simulação realista da 0.1.1.130.
- O teste passa a proteger o uso do único `MatchEngine` e as substituições automáticas de ambos os times CPU.
- Nenhuma regra de jogo ou tela foi alterada nesta microcorreção.

Consulte `docs/RELEASE_0.1.1.132.md`.

## Estado funcional da release 0.1.1.131

## Correção do analyzer no cartão amarelo

- Remove operadores nulos redundantes dentro do ramo em que o jogador advertido já foi validado como não nulo.
- Elimina os três avisos fatais do log 84 sem alterar as probabilidades ou regras disciplinares.
- A análise do vídeo da apresentação da partida foi mantida separada: nenhuma mudança visual do campo integra esta microcorreção.

Consulte `docs/RELEASE_0.1.1.131.md`.

## Estado funcional da release 0.1.1.130

## Simulação de partidas mais realista

- Corrige os imports de `FormationTypeX` e `MentalityX` que bloqueavam `flutter analyze` nas telas de técnico.
- `MatchStrengthCalculator` combina overall efetivo com finalização, criação, marcação, físico e atributos de goleiro por setor.
- `MatchProbabilityCalculator` calcula volume de gols, chutes e faltas pelo confronto; quem perde passa a assumir mais risco após os 55 minutos.
- Cartões, faltas e lesões respeitam perfil do atleta, pressão, minuto e carga física; a CPU também usa até três trocas em suas partidas de fundo.
- O resolvedor CPU usa o Match Engine mesmo em competição de segundo plano, preservando gols, artilharia, cartões, suspensões, fadiga e lesões.

Consulte `docs/RELEASE_0.1.1.130.md`.

## Estado funcional da release 0.1.1.129

## Confiabilidade, diretoria e técnicos CPU

- `GameController.commitCareer` só atualiza a sessão após a confirmação do SQLite e registra falhas de gravação no diagnóstico.
- Migrações V1 preservam payloads inválidos em `career_save_recovery`; o upgrade também executa todas as etapas necessárias de forma sequencial.
- `BoardObjective` persiste meta anual e confiança; a Home mostra a meta e o avanço diário produz avaliação semanal baseada na tabela e no caixa.
- `LiveRoundSimulator` e as simulações de competição usam formação e estilo do `ManagerProfile` do clube CPU.
- Notícias recentes ficam limitadas a 120 e o arquivo persistente retém até 400 eventos antigos; a tela de notícias consulta os dois conjuntos.
- Formatos de copas/grupos continuam bloqueados por `CompetitionScheduleEngine.activationBlockReason` até que regras e dados reais sejam cadastrados.

Consulte `docs/RELEASE_0.1.1.129.md`.

## Estado funcional da release 0.1.1.128

## Notícias e técnicos mais completos

- `CareerNewsEngine` cria prévia de confronto, panorama semanal da tabela e reportagens pós-jogo exclusivamente a partir de fixtures, tabela, jogadores e Match Engine já persistidos.
- O banco padrão passa a ter um técnico fictício e distinto por clube; o banco legado com todos os nomes `Técnico CPU` é reparado durante a normalização.
- A escolha de técnico e `ManagerProfileScreen` exibem origem, contrato, experiência, estilo, formação, mentalidade, tempo no cargo e situação real.
- A geração dos jogadores permanece a mesma: nomes fictícios, atributos e visual estáveis pelo seed, sem mudança nas regras.

Consulte `docs/RELEASE_0.1.1.128.md`.

## Estado funcional da release 0.1.1.127

## Correções do log 81

- Escalação aberta pelo pré-jogo recebe retorno explícito, preservando as alterações feitas.
- Banco e elenco continuam paginados, agora ordenados e identificados por setores, com indisponíveis ao final.
- O analyzer passou no workflow 81; os dois testes estruturais restantes foram corrigidos.

Consulte `docs/RELEASE_0.1.1.127.md`.

## Estado funcional da release 0.1.1.126

## Correção do log 80

- `CompactFormationPitch` agora importa `player.dart`, disponibilizando `PlayerPositionX.label`.
- O único erro do analyzer no log 80 é corrigido sem mudança visual ou funcional.

Consulte `docs/RELEASE_0.1.1.126.md`.

## Estado funcional da release 0.1.1.125

## Escalação integrada ao novo design

- A aba Escalação compartilha o campo compacto com Táticas e usa o cabeçalho padrão, sem o antigo título interno grande.
- Formação, autoescalação, troca de titulares, perfis e disponibilidade continuam conectados aos dados reais da carreira.
- Banco e elenco usam paginação horizontal de cinco atletas, mantendo a página principal sem rolagem vertical.

Consulte `docs/RELEASE_0.1.1.125.md`.

## Estado funcional da release 0.1.1.124

## Calendário, Táticas e Configurações fiéis aos mockups

- Calendário usa layout fixo com Mês, Agenda e Resultados; pagina listas maiores sem rolagem e mostra apenas partidas e eventos persistidos.
- Táticas usa campo vertical, formação, titulares e banco reais; mantém apenas Mentalidade, Pressão, Linha defensiva, Ritmo e Construção, já suportados pelo Match Engine.
- Configurações usa cartões compactos sem rolagem para áudio, vibração, velocidade, duração, bola, perfil, carreira e informações do jogo.
- `matchSpeed` 1x/2x/4x volta a atuar no relógio de apresentação da partida, sem alterar simulação, resultado ou estatísticas.
- As ações antigas de áudio avançado, aparência, novidades, contato, Pix, voltar às carreiras e exclusão continuam acessíveis.

Consulte `docs/RELEASE_0.1.1.124.md`.

## Estado funcional da release 0.1.1.123

## Correção do log 77

- `flutter analyze --no-pub` já passava sem problemas no log 77.
- 291 testes passavam e 3 falhavam por regressões pontuais da reorganização recente de Finanças/Transferências.
- As seções expansíveis de Estádio e Patrocínios voltaram de forma funcional apenas no modal de detalhes, mantendo a tela financeira principal sem rolagem.
- A renovação contratual agora grava o lançamento financeiro com `next.currentDate`, isto é, a data do estado efetivamente persistido.


- corrige os três warnings restantes do log 76 sem alterar comportamento funcional: duas asserções de não-nulo redundantes no saldo projetado e o widget privado `_FinanceExpansion` sem uso;
- a tela de Finanças continua compacta e integrada ao mesmo `CareerState.finances`, orçamento, caixa e folha já persistidos;
- Transferências, contratos, empréstimos, saves, schema 14 e Match Engine permanecem inalterados.

Consulte `docs/RELEASE_0.1.1.123.md`.

## Estado funcional da release 0.1.1.121

- corrige a falha de análise estática do log 75 sem mudar o comportamento funcional da release 0.1.1.120;
- `FinanceBalanceOverview` volta a encerrar corretamente o método `build` e a própria classe, tornando `FinanceBalanceChart`, `FinanceCategoryAmount`, `FinanceSalaryPanel` e os demais componentes financeiros novamente tipos de nível superior válidos;
- `FinancesScreen` importa explicitamente `CareerState` e `MarketScreen` importa `transfer.dart` para disponibilizar `TransferOperationResult` aos arquivos `part`;
- a ordenação de contratos deixa de usar cascade desnecessário, eliminando o único aviso independente registrado pelo analyzer;
- Transferências centralizadas, Finanças compactas, persistência, schema 14 e Match Engine permanecem inalterados.

Consulte `docs/RELEASE_0.1.1.121.md`.


## Estado funcional da release 0.1.1.120

- `TransferNegotiation` passa a representar compra, venda, renovação e empréstimo, com status recebido, em análise, contraproposta, acordo possível, recusada, concluída ou encerrada;
- `MarketCareerEngine` é a fonte de verdade para iniciar, revisar, responder, concluir e encerrar negociações; nenhuma proposta altera jogador, contrato, elenco ou caixa antes da conclusão explícita;
- Mercado preserva busca, filtros e perfis, agora organizado nas abas Mercado, Observados e Negociações; Home e Caixa de entrada abrem a Central de Negociações para propostas e respostas;
- `PlayerLoan` persiste clube de origem e prazo: o atleta emprestado sai temporariamente do elenco/folha da origem, entra no elenco/folha do receptor, permanece renovável pelo dono do contrato e retorna automaticamente no prazo;
- compras, vendas, luvas e renovações gravam `FinanceTransaction` com `career.currentDate`; parcelas futuras não geram caixa negativo, ficam pendentes quando o comprador não pode pagar e registram compra ou venda no livro-caixa do usuário quando liquidadas;
- propostas abertas reservam orçamento de transferências, entrada e luvas para impedir compromissos simultâneos acima dos valores reais disponíveis;
- `FinancesScreen` mantém Resumo sem rolagem vertical; previsões, distribuição, histórico, patrocínios e orçamentos ficam em painéis de detalhes, usando somente os dados persistidos;
- schema de carreira 14 mantém retrocompatibilidade com saves antigos sem campos de empréstimo ou tipo de negociação.

Consulte `docs/RELEASE_0.1.1.120.md`.


## Estado funcional da release 0.1.1.119

- redesenha `FinancesScreen` com abas Resumo, Receitas, Despesas e Salários, preservando `CareerState.finances` como livro-caixa único;
- `FinanceDashboardEngine` reconstrói saldos mensais a partir do caixa atual e dos lançamentos persistidos, sem salvar ou manter uma segunda lista de valores;
- a previsão usa somente até três meses fechados que já possuem lançamentos; sem histórico, a UI informa a indisponibilidade em vez de inventar números;
- categorias, filtros e atalhos levam aos módulos reais de Estádio, Mercado, Contratos, Patrocínios e Orçamentos;
- novos lançamentos de compra, venda, renovação e bônus de assinatura usam `career.currentDate`; dados antigos com data do aparelho são ajustados apenas para a visualização financeira;
- não adiciona categorias sem fluxo real, como Base ou Comissão técnica, e não altera Match Engine, resultados, schema, IDs ou saves.

Consulte `docs/RELEASE_0.1.1.119.md`.


## Estado funcional da release 0.1.1.118

- redesenha `PreMatchScreen` seguindo a referência aprovada, sem técnico, clima ou árbitro;
- `PreMatchReferenceHero` exibe competição, clubes, data/hora, estádio e forma recente calculada dos dois clubes;
- `PreMatchTacticalComparison` usa formação/tática real do usuário e a mesma derivação CPU de `LiveRoundSimulator` para o rival, com força calculada por `MatchStrengthCalculator`;
- `PreMatchProbableLineups` exibe os titulares reais do usuário e os onze selecionados para a CPU por `LineupEngine.autoSelect`;
- `PreMatchAbsences` compara lesões, suspensões da competição e baixa condição dos dois clubes;
- os três cards aprovados abrem Escalação, Tática e o seletor de Uniformes em diálogo centralizado;
- `Simular` reutiliza `LiveMatchController.prepareMatch()` e `finishMatch()` e segue diretamente ao `ResultScreen`;
- duração da transmissão deixa o Pré-jogo, mas permanece nas Configurações;
- Match Engine, estádio, músicas, persistência e regras de resultado permanecem inalterados.

Consulte `docs/RELEASE_0.1.1.118.md`.


## Estado funcional da release 0.1.1.117

- corrige os dois testes de `visual_navigation_consistency_test.dart` que bloquearam o CI da 0.1.1.116, enquanto o `flutter analyze` já estava limpo;
- `StadiumOverviewCard` usa acento legível derivado da cor primária do clube e contraste calculado quando há ícone sobre esse acento;
- `StadiumScreen` calcula fundos realmente disponíveis com `min(orçamento do estádio, caixa do clube)` e repassa esse limite para a lista de obras e para a melhoria sugerida;
- a melhoria sugerida não abre a ação quando o saldo/orçamento é insuficiente e comunica esse estado diretamente no card;
- mantém integralmente os três sistemas criados na 0.1.1.116, os assets do estádio, Match Engine e playlist.

Consulte `docs/RELEASE_0.1.1.117.md`.


## Estado funcional da release 0.1.1.116

- redesenha `StadiumScreen` conforme a referência visual aprovada, usando os assets WebP do estádio em vez do antigo `CustomPainter`;
- mantém dados reais de clube, temporada, saldo, orçamento, estádio, capacidade, ingresso e projeção de público;
- adiciona ao `Stadium` quatro condições persistentes (`pitchCondition`, `structureCondition`, `securityCondition`, `comfortCondition`), nível de centro de treinamento e histórico de `StadiumProject`;
- `StadiumEngine.advanceDay` conclui obras vencidas e aplica desgaste gradual das condições;
- `ClubAdministrationEngine.upgradeStadium` agora inicia uma obra e só aplica o nível quando o prazo termina;
- adiciona manutenção geral e melhoria do centro de treinamento usando orçamento do departamento Estádio e transações financeiras existentes;
- preserva retrocompatibilidade: saves antigos recebem valores padrão e lista de obras vazia;
- mantém Match Engine, partidas, músicas e IDs existentes inalterados.

Consulte `docs/RELEASE_0.1.1.116.md`.


## Estado funcional da release 0.1.1.115

- corrige a falha de análise estática da 0.1.1.114 em `HomeClubHeader`;
- substitui o uso inválido de `Container(minHeight: 104)` por `constraints: BoxConstraints(minHeight: 104)`;
- mantém o mesmo objetivo visual e não desfaz a revisão da Home da 0.1.1.114;
- preserva Match Engine, saves, schema, IDs, regras, resultados, playlist e assets.

Consulte `docs/RELEASE_0.1.1.115.md`.

## Estado funcional da release 0.1.1.114

- realinha a Home à segunda referência visual fornecida pelo usuário, removendo o excesso de verde observado no print real;
- restaura `HomeTopBar`, amplia o cabeçalho do clube e usa o verde escuro somente na ação principal;
- aumenta os ícones dos seis atalhos, mantém seus cards em azul-grafite e reforça Próxima Partida/Resumo sem mudar os dados consumidos;
- Classificação e Artilharia passam a dividir a largura igualmente, usam fundo azul-grafite e rodapés discretos em vez do gradiente verde;
- compacta Notícias para três entradas na Home e deixa a barra inferior sem indicador em cápsula;
- corrige o teste de identidade visual do Elenco para acompanhar `_SquadTable`/`_SquadPlayerRow`, eliminando a falha real do log 65 sem reintroduzir `PlayerCard`;
- preserva Match Engine, saves, schema, IDs, regras, resultados, playlist e assets.

Consulte `docs/RELEASE_0.1.1.114.md`.

## Estado funcional da release 0.1.1.113

- redesenha a tela `SquadScreen` no formato compacto da referência fornecida pelo usuário;
- elimina a faixa de abas de Elenco e usa uma lista única com colunas de número, jogador, posição, GER e moral;
- preserva busca e filtros existentes em ações compactas no AppBar, sem criar novos módulos;
- exibe no topo apenas dados que já existem em `CareerState`/`Club` e no rodapé totais derivados do próprio elenco;
- o acesso pela Home passa `showBackButton: true`, enquanto a aba do `GameShell` mantém o comportamento de navegação atual;
- preserva Match Engine, saves, schema, IDs, regras, resultados, playlist e assets.

Consulte `docs/RELEASE_0.1.1.113.md`.

## Estado funcional da release 0.1.1.112

- corrige a falha de `app_info_test.dart` observada no GitHub Actions da 0.1.1.111;
- mantém `AppInfo.recentReleases` com exatamente as três versões mais recentes, como a tela Sobre / Novidades e o teste esperam;
- preserva o histórico completo de releases na pasta `docs/`, sem acumular todas elas na lista exibida pelo aplicativo;
- não altera as cinco músicas otimizadas, player, Match Engine, saves, IDs, regras ou resultados.

Consulte `docs/RELEASE_0.1.1.112.md`.

## Estado funcional da release 0.1.1.111

- mantém as cinco músicas padrão escolhidas na 0.1.1.109, sem adicionar ou remover faixas;
- recomprime somente esses assets de Vorbis para Opus dentro de OGG, em estéreo e com duração integral;
- reduz o conjunto de 10.386.273 para 8.852.371 bytes (~14,8%), sem mudar nomes de arquivos nem `AudioCatalog`;
- preserva player, efeitos, Match Engine, saves, IDs e regras.

Consulte `docs/RELEASE_0.1.1.111.md`.

## Estado funcional da release 0.1.1.110

- corrige o teste estrutural da Home que ainda esperava componentes de layouts anteriores;
- mantém o layout atual sem recolocar `HomeFinanceGrid`, `HomeMainOverview`, `HomeRecentMatches` ou `_CompactAdvanceButton` apenas para satisfazer o teste antigo;
- passa a validar `HomePrimaryActionButton`, `HomeQuickAccess`, `HomeNextMatchCard`, `HomeSeasonSummaryRow`, `HomeLeagueAndScorers` e `HomeNewsHighlights`;
- preserva Match Engine, saves, IDs, regras e a playlist reduzida da 0.1.1.109.

Consulte `docs/RELEASE_0.1.1.110.md`.

## Estado funcional da release 0.1.1.109

- reduz a playlist padrão do menu para exatamente cinco faixas OGG fornecidas em `musicasmenu.zip` e remove as outras seis;
- remove `al-sistemas.json` e todas as dependências funcionais desse arquivo no versionamento, testes e GitHub Actions;
- adota `VERSION` como fonte canônica da release visível; o build do `pubspec.yaml` continua sendo o `versionCode` Android;
- atualiza a documentação obrigatória desta entrega;
- preserva Match Engine, saves, IDs, regras e resultados da partida.

Consulte `docs/RELEASE_0.1.1.109.md`.

## Estado funcional da release 0.1.1.108

- corrige o único warning apontado pelo `flutter analyze` da 0.1.1.107;
- remove o parâmetro opcional `icon` de `_DashboardSectionHeader`, pois nenhuma chamada o utilizava;
- preserva o visual atual de Classificação/Artilharia e não altera Match Engine, saves, IDs ou regras.

Consulte `docs/RELEASE_0.1.1.108.md`.

## Estado funcional da release 0.1.1.107

- substitui a interpolação linear uniforme do renderer por estados individuais de velocidade, aceleração, frenagem, atraso e curvatura determinística;
- conecta visualmente o atleta ativo ao `event.start` já produzido pelo Match Engine, sem modificar a timeline;
- corrige a apresentação de pênaltis para mover somente cobrador, goleiro e jogadores que realmente precisam sair da área;
- escalona o retorno à formação por setores, sincroniza a passada à velocidade e estabiliza as âncoras dos nomes;
- preserva integralmente Match Engine, resultados, eventos, coordenadas, `CareerState` schema 13, IDs, saves e multi-competição; nenhuma imagem foi adicionada.

Consulte `docs/RELEASE_0.1.1.107.md`.

## Estado funcional da release 0.1.1.106

- adiciona seleção pré-jogo entre os três uniformes cadastrados do clube do usuário e resolve automaticamente a combinação adversária com maior contraste;
- exibe nomes compactos e responsivos junto aos jogadores, com posicionamento adaptativo para reduzir colisões e prioridade para goleiro/atleta da jogada;
- diferencia goleiros com kits calculados especificamente para a partida, mangas longas, luvas e detalhes próprios;
- refina redes e traves em profundidade, marcações, textura procedural do gramado, bola, sombras e suavização visual dos movimentos;
- preserva integralmente o Match Engine, seus resultados/eventos/coordenadas, `CareerState` schema 13, IDs, saves e multi-competição; nenhuma imagem foi adicionada.

Consulte `docs/RELEASE_0.1.1.106.md`.

## Estado funcional da release 0.1.1.105

- mantém o campo restaurado da 0.1.1.91/0.1.1.104 e adiciona profundidade apenas aos elementos móveis da partida;
- jogadores ganham escala por profundidade, ordenação visual única entre os dois times, uniforme real com volume, sombras, animação de passada e goleiro diferenciado;
- bola ganha arco/altura visual com sombra independente e a rede reage a gols já apresentados;
- preserva HUD, replay, Match Engine, `CareerState` schema 13, IDs, saves e multi-competição.

Consulte `docs/RELEASE_0.1.1.105.md`.

## Estado funcional da release 0.1.1.104

- restaura somente o renderer visual da partida ao padrão existente na 0.1.1.91, sem reverter o restante do projeto;
- o painel volta à proporção `105 / 68`, com campo retangular, estádio Canvas, jogadores e mapeamento linear anteriores;
- remove do caminho de renderização o campo WebP e a projeção introduzidos nas releases posteriores, mantendo esses assets apenas como arquivos não utilizados por enquanto;
- preserva HUD, placar, timeline, replay, narração, estatísticas, substituições, Match Engine, `CareerState` schema 13, IDs, saves e multi-competição.

Consulte `docs/RELEASE_0.1.1.104.md`.

## Estado funcional da release 0.1.1.103

- corrige o único problema de analyzer da 0.1.1.102 removendo o import redundante `dart:ui` do teste visual da partida;
- preserva integralmente o novo campo em imagem, projeção, jogadores, bola, HUD, Match Engine, `CareerState` schema 13, saves, IDs e multi-competição.

Consulte `docs/RELEASE_0.1.1.103.md`.

## Estado funcional da release 0.1.1.102

- integra `assets/images/match/match_field.webp` como cenário completo principal da partida ao vivo, com gramado, linhas, gols, arquibancada e iluminação já incorporados na imagem;
- o Flame deixa de redesenhar o campo procedural no caminho normal e passa a sobrepor apenas jogadores, bola, destaques e animações;
- calibra a projeção dos `FieldPoint` ao trapézio real do novo asset, preservando a rotação horizontal já existente e sem modificar coordenadas/eventos do Match Engine;
- mantém `stadium_crowd.webp` e o renderer procedural anterior como fallback caso o novo asset falhe ao decodificar;
- preserva `CareerState` schema 13, IDs, saves, multi-competição e Match Engine.

Consulte `docs/RELEASE_0.1.1.102.md`.

## Estado funcional da release 0.1.1.101

- restaura `.github/workflows/flutter-ci.yml`, removido do pacote 0.1.1.100 porque o ZIP não continha arquivos ocultos;
- o workflow restaurado mantém `push`, `pull_request` e `workflow_dispatch`, usa Flutter estável versionado e publica somente `tatica-manager-<versão>.apk` como Artifact;
- restaura também `.gitignore` e `android/.gitignore` da última base válida;
- preserva integralmente as alterações de código da 0.1.1.100, `CareerState` schema 13, saves, IDs, multi-competição e Match Engine.

Consulte `docs/RELEASE_0.1.1.101.md`.

## Estado funcional da release 0.1.1.100

- atualiza a release visível para `0.1.1.100` (versionCode `101`, pubspec `0.1.1+101`);
- não há alterações de código nesta entrega, apenas metadados de versão/documentação;
- não altera campo, jogadores, Match Engine, eventos, placar, `CareerState` schema 13, saves, IDs ou multi-competição.

Consulte `docs/RELEASE_0.1.1.100.md`.

## Estado funcional da release 0.1.1.98

- redesenha os jogadores da partida ao vivo como tokens sólidos de alto contraste (corpo em cápsula única com padrão do uniforme, cabeça simples, sombra e brilho sutis) no lugar da figura anatômica fina que virava mancha na escala real da tela;
- deixa o gramado mais verde/saturado, com listras de corte mais contrastantes, linhas do campo mais grossas e perspectiva mais acentuada para o efeito de câmera de transmissão;
- não altera Match Engine, eventos, placar, `CareerState` schema 13, saves, IDs ou multi-competição.

Consulte `docs/RELEASE_0.1.1.98.md`.

## Estado funcional da release 0.1.1.97

- corrige as duas falhas de teste restantes do GitHub Actions da 0.1.1.96 depois de `flutter analyze` passar sem problemas;
- atualiza `live_match_visual_experience_test.dart` para a nova perspectiva e escala do campo redesenhado;
- limita `AppInfo.recentReleases` às três releases mais recentes, preservando o contrato da tela Sobre/Novidades;
- não altera campo, torcida, Match Engine, `CareerState` schema 13, saves, IDs ou multi-competição.

Consulte `docs/RELEASE_0.1.1.97.md`.

## Estado funcional da release 0.1.1.96

- corrige o único erro `undefined_method` revelado pelo GitHub Actions da 0.1.1.95 em `match_pitch_visuals.dart`;
- usa `drawMatchBallGraphic`, que é a API real já existente em `match_ball_styles.dart`, eliminando também o warning de import não utilizado;
- não altera o campo redesenhado, a torcida, o Match Engine, `CareerState` schema 13, saves, IDs ou multi-competição.

Consulte `docs/RELEASE_0.1.1.96.md`.

## Estado funcional da release 0.1.1.95

- redesenha o gramado da partida praticamente do zero para se reaproximar do mockup aprovado;
- adota nova geometria do campo, marcações mais limpas, gols refeitos, moldura de estádio e iluminação/entorno melhor equilibrados;
- passa a desenhar os jogadores respeitando profundidade visual e reduz novamente a escala deles dentro do campo, sem alterar coordenadas ou eventos do Match Engine;
- mantém a torcida WebP como fundo, preserva `CareerState` schema 13, IDs, saves, multi-competição e Flame exclusivamente como apresentação visual.

Consulte `docs/RELEASE_0.1.1.95.md`.

## Estado funcional da release 0.1.1.94

- aproxima novamente a partida ao vivo do mockup aprovado, reduzindo a perspectiva exagerada do campo e a escala dos bonecos sem alterar coordenadas/eventos do Match Engine;
- reforça placar, rodada, timeline e controles como elementos de transmissão;
- transforma posse, chutes, chutes no gol e cartões em um painel visual mais próximo da referência, calculado somente com eventos já apresentados;
- mantém o asset de torcida da 0.1.1.93 como fundo e o Canvas como fallback;
- preserva `CareerState` schema 13, IDs, saves, multi-competição e Flame exclusivamente como apresentação visual.

Consulte `docs/RELEASE_0.1.1.94.md`.

## Estado funcional da release 0.1.1.93

- integra a torcida noturna criada para a partida como asset WebP otimizado, carregado apenas pela camada visual Flame;
- o asset fica atrás do campo em perspectiva, jogadores, bola e eventos, preservando Canvas como fallback caso a imagem falhe;
- corrige o único erro `undefined_identifier` do GitHub Actions da 0.1.1.92 em `live_match_visual_experience_test.dart`;
- preserva Match Engine, timeline, placar, cartões, substituições, saves, IDs e fundação multi-competição.

Consulte `docs/RELEASE_0.1.1.93.md`.

## Estado funcional da release 0.1.1.92

- reformula o renderer Flame da partida para uma apresentação horizontal em perspectiva sem tocar no Match Engine;
- desenha gramado trapezoidal, linhas projetadas, gols com profundidade, arquibancadas, torcida e iluminação diretamente por Canvas, sem criar imagem nova;
- jogadores ficam maiores, recebem variações visuais determinísticas e usam os padrões reais de `homeKit`/`awayKit` já persistidos nos clubes;
- placar, faixa da rodada, controles e timeline de eventos já apresentados passam a seguir uma linguagem de transmissão mais próxima da referência;
- remodela a Passagem do Tempo com Hoje/Amanhã e processos reais do avanço diário, mantendo o mesmo `advanceDay()`;
- preserva `CareerState` schema 13, IDs, saves, calendário multi-competição, CPU, mercado, contratos e Match Engine.

Consulte `docs/RELEASE_0.1.1.92.md`.

## Estado funcional da release 0.1.1.91

- aumenta em 3 px/lp a base tipográfica da Home sem aumentar as dimensões declaradas dos cards, usando `FittedBox` nas áreas mais estreitas;
- tabela compacta passa a usar o nome completo dos clubes;
- Próxima Partida usa escudos 10 px maiores, `AVANÇAR DIA` e `JOGAR PARTIDA`, e a Home encurta `Campeonato Brasileiro Série A` para `Brasileiro Série A`;
- Últimas Partidas recebe indicação de rodada e rótulo `RODADA`;
- corrige os quatro problemas de analyzer da 0.1.1.90 no pré-jogo sem alterar o design aprovado;
- preserva `CareerState` schema 13, IDs, saves, calendário multi-competição, CPU, mercado, contratos e Match Engine.

Consulte `docs/RELEASE_0.1.1.91.md`.

## Estado funcional da release 0.1.1.90

- remodela visualmente a Preparação da Partida sem alterar regras do jogo;
- adiciona hero do confronto com dados reais e reutiliza o fundo de estádio já existente na Home;
- reorganiza duração da transmissão e plano de jogo mantendo os mesmos comandos atuais;
- mostra os 11 titulares em campo tático somente leitura usando as coordenadas reais da formação e OVR efetivo;
- mantém indisponíveis separados e preserva o fluxo real de iniciar partida pelo `LiveMatchController`;
- preserva `CareerState` schema 13, IDs, saves, calendário multi-competição, CPU, mercado, contratos e Match Engine.

Consulte `docs/RELEASE_0.1.1.90.md`.

## Estado funcional da release 0.1.1.89

- refina tipografia e proporções da Home mantendo a densidade da 0.1.1.88;
- aumenta escudos da Próxima Partida, informações do estádio, data/hora e faixa Dia de jogo/Preparação;
- aumenta títulos de Finanças, atalhos, Notícias, classificação e artilheiros;
- remove os rodapés Ver tabela/Ver ranking e torna os cards de classificação e artilharia acionáveis;
- passa a mostrar até quatro notícias e adiciona Últimas Partidas com dados de `matchHistory` quando existe espaço vertical suficiente;
- atalhos podem exibir ponto de atenção apenas para condições reais existentes no estado da carreira;
- preserva `CareerState` schema 13, IDs, saves, calendário multi-competição, CPU, mercado, contratos e Match Engine.

Consulte `docs/RELEASE_0.1.1.89.md`.

## Estado funcional da release 0.1.1.88

- refina a densidade visual da Home sem sacrificar legibilidade;
- move Avançar/Jogar para o centro da faixa de informações da Próxima Partida, substituindo o horário duplicado;
- aumenta tipografia de próximo jogo, atalhos, notícias, classificação e artilheiros;
- remove escudos da tabela ultracompacta e equilibra a altura do bloco Notícias / Série A / Artilheiros;
- preserva `CareerState` schema 13, IDs, saves, calendário multi-competição, CPU, mercado, contratos e Match Engine.

Consulte `docs/RELEASE_0.1.1.88.md`.

## Estado funcional da release 0.1.1.87

- corrige a única falha do GitHub Actions da 0.1.1.86 depois de `flutter analyze` passar e 270 de 271 testes serem aprovados;
- atualiza `calendar_and_standings_ui_test.dart` para procurar o rótulo compacto atual `PREPARAÇÃO • ...`, em vez do texto antigo `PREPARAÇÃO EM ANDAMENTO`;
- não altera código funcional da Home, partida, saves, IDs, fundação multi-competição ou Match Engine.

Consulte `docs/RELEASE_0.1.1.87.md`.

## Estado funcional da release 0.1.1.86

- corrige o único erro `undefined_identifier` do GitHub Actions da 0.1.1.85 em `test/live_substitution_pause_test.dart`;
- usa string raw na expectativa que valida o texto dinâmico `Confirmar ${plannedChanges.length} trocas`, evitando que o próprio teste tente resolver `plannedChanges`;
- não altera código funcional da partida, fluxo de substituições, Home, saves, IDs, fundação multi-competição ou Match Engine.

Consulte `docs/RELEASE_0.1.1.86.md`.

## Estado funcional da release 0.1.1.85

- compacta a Home para reduzir rolagem e aproximar proporções da referência enviada pelo usuário;
- reduz cabeçalho, finanças, próxima partida, preparação e atalhos sem alterar os dados exibidos;
- move Avançar para o canto superior direito da Próxima Partida;
- reorganiza Confiança da Diretoria para porcentagem primeiro e estádio depois, removendo a foto do estádio;
- passa a compor Notícias, classificação e artilheiros na mesma linha em larguras compatíveis, com modo ultracompacto da tabela;
- usa melhor as cores reais do clube no quadro do escudo e preserva `CareerState` schema 13, saves, IDs, multi-competição, CPU, mercado, contratos e Match Engine.

Consulte `docs/RELEASE_0.1.1.85.md`.

## Estado funcional da release 0.1.1.84

- melhora o fluxo da janela de substituições: a escolha de uma troca não fecha mais o sheet;
- permite preparar várias trocas, revisar/remover o lote e aplicar somente ao tocar em `Confirmar trocas`;
- adiciona `substituteMany` ao `LiveMatchController`, validando o lote completo antes de modificar a sessão e ressimulando apenas uma vez;
- várias trocas confirmadas juntas permanecem no mesmo minuto e consomem uma única janela;
- cancelar o sheet não aplica nenhuma troca preparada;
- preserva cinco substituições, três janelas, intervalo sem consumir janela, Match Engine, Flame somente visual, `CareerState` schema 13, saves, IDs e multi-competição.

Consulte `docs/RELEASE_0.1.1.84.md`.

## Estado funcional da release 0.1.1.83

- completa a regra de substituições da partida ao vivo com cinco jogadores no máximo e três janelas durante o tempo regulamentar;
- várias trocas feitas no mesmo minuto usam a mesma janela e o intervalo não consome uma janela, embora continue contando no limite de cinco jogadores;
- centraliza a regra em `lib/game/match/live_substitution_rules.dart`, com `LiveMatchController` mantendo a aplicação e a UI apenas antecipando/exibindo o estado;
- substitui o teste puramente textual por regressões funcionais da regra e mantém o bloqueio de retorno de jogador já substituído;
- preserva `CareerState` schema 13, IDs, saves, calendário multi-competição, CPU, mercado, contratos, finanças e o Match Engine de simulação.

Consulte `docs/RELEASE_0.1.1.83.md`.

## Estado funcional da release 0.1.1.82

- corrige a única falha restante do GitHub Actions da 0.1.1.81: 266 testes passaram e apenas a expectativa estrutural de `Departamento\nMédico` falhou;
- usa string raw para comparar literalmente o escape `\n` presente no código Flutter, sem modificar o rótulo ou a UI;
- preserva integralmente layout, assets WebP, `CareerState` schema 13, IDs, saves, fundação multi-competição, CPU, mercado, contratos, finanças e Match Engine.

Consulte `docs/RELEASE_0.1.1.82.md`.

## Estado funcional da release 0.1.1.81

- corrige a causa real dos 33 erros do `flutter analyze` da 0.1.1.80: faltava fechar `_HomeBackdrop` antes das classes `_DayAdvanceTransition` e `_UnemployedHome`;
- adiciona regressão estrutural em `calendar_and_standings_ui_test.dart` para proteger esse fechamento;
- preserva integralmente o layout visual da Home 0.1.1.80 e seus dois assets WebP;
- não altera `CareerState` schema 13, IDs, saves, calendário multi-competição, CPU, mercado, contratos, finanças ou Match Engine.

Consulte `docs/RELEASE_0.1.1.81.md`.

## Estado funcional da release 0.1.1.80

- refina a Home recém-reformulada para deixá-la mais integrada visualmente sem mexer nas regras da carreira;
- adiciona um backdrop próprio para a Home e enquadra atalhos, notícias, classificação e artilharia dentro de um bloco inferior mais coeso;
- substitui o carrossel de notícias por uma lista compacta para aproximar mais conteúdo do primeiro enquadramento;
- reorganiza a visão principal aproximando Confiança da Diretoria e Panorama da Temporada, além de reforçar acessos de tabela e ranking;
- preserva `CareerState` schema 13, IDs, saves, calendário multi-competição, CPU, mercado, contratos, finanças e Match Engine.

Consulte `docs/RELEASE_0.1.1.80.md`.

## Estado funcional da release 0.1.1.79

- reformula visualmente a Home seguindo a referência aprovada, mantendo todos os valores exibidos ligados aos dados reais do save;
- adiciona fundos originais de estádio para Próxima Partida e card do estádio, otimizados em WebP;
- reorganiza cabeçalho, cards financeiros, partida, confiança da diretoria, panorama da temporada e avanço;
- conecta o Panorama da Temporada à classificação existente, corrigindo o chevron que antes aparentava interação sem ação;
- separa componentes visuais da Home em arquivos menores sem criar arquitetura paralela;
- preserva `CareerState` schema 13, IDs, saves, calendário multi-competição, CPU, mercado, contratos e Match Engine.

Consulte `docs/RELEASE_0.1.1.79.md`.

## Estado funcional da release 0.1.1.78

- corrige o bloqueio de virada de temporada visto no GitHub Actions da 0.1.1.77: `CareerState.seasonComplete` passa a verificar os fixtures efetivamente disputados de cada competição carregada, evitando depender de um flag `completed` persistido que pode estar desatualizado em fluxos legados;
- mantém `CompetitionSeasonState.completed` como fallback apenas para competições carregadas sem fixtures persistidos;
- atualiza `match_participation_fatigue_test.dart` para validar a arquitetura atual: `LiveMatchController` monta participantes e delega a aplicação física/estatística ao `MatchCareerImpactEngine`;
- preserva `CareerState` schema 13, IDs, saves, calendário multi-competição, CPU, classificação e Match Engine.

Consulte `docs/RELEASE_0.1.1.78.md`.

## Estado funcional da release 0.1.1.77

- corrige os dois erros `map_value_type_not_assignable` / `argument_type_not_assignable` revelados pelo GitHub Actions da 0.1.1.76;
- `CompetitionStateEngine` passa a declarar explicitamente `List<Standing>` no caminho de competição sem tabela, eliminando a inferência `List<dynamic>`;
- adiciona regressão para competição sem classificação, sem mudar `CareerState` schema 13, IDs, saves, calendário multi-competição ou Match Engine.

Consulte `docs/RELEASE_0.1.1.77.md`.

## Estado funcional da release 0.1.1.76

- evolui `CareerState` para schema 13 com `CompetitionSeasonState` independente por `competitionId`;
- mantém fixtures em um calendário global conciliado, permitindo o mesmo clube em liga, estadual e copa sem duplicar elenco ou Match Engine;
- separa classificação, estatísticas e disciplina por competição e mantém `standings`/`roundIndex` legados como espelho da competição principal;
- adiciona metadados de fase/grupo/confronto/ida-volta em `MatchFixture` e preserva os IDs históricos da Série A;
- jogos CPU de todas as competições carregadas avançam pela data correta; `full` continua no Match Engine e `background` no resolvedor estatístico leve;
- o Match Engine não foi refatorado desnecessariamente: ele já devolve `MatchResult` sem conhecer `CareerState`, tabela ou persistência;
- o catálogo passa a suportar futuramente torneios internacionais fora da hierarquia de um país, sem cadastrar competições fictícias nesta release;
- corrige o erro real do GitHub Actions em `league_selection_step.dart` (`AppColors.text` inexistente) e o lint correspondente do teste;
- migrações de identidade alcançam também participantes e classificações persistidas dentro de fases/grupos.

Consulte `docs/MULTI_COMPETITION_FOUNDATION.md` e `docs/RELEASE_0.1.1.76.md`.

## Estado funcional da release 0.1.1.75

### Seleção de ligas e carregamento por save

- `CareerLeagueSetup` (schema 12) persiste `full`, `background` e `unloaded` por `competitionId`; a competição do clube do usuário é sempre `full`.
- A criação usa `CareerLeaguePlanner` e `LeagueSelectionStep`; presets trabalham somente com `CompetitionCatalog`, sem dados fictícios.
- `CareerFactory` materializa apenas clubes de competições carregadas. A Série A atual continua completa e com 38 rodadas derivadas do calendário.
- `CpuFixtureResolver` mantém `MatchEngine.simulate` para ligas completas e usa `BackgroundFixtureResolver` apenas em competição explicitamente `background`; Flame continua visual.
- SQLite v3 adiciona resumo de save e `listSaves()` não seleciona `payload`; migração v2 -> v3 preserva o JSON original e preenche metadados derivados.
- Alterar ligas depois de iniciar a carreira continua desabilitado até existir política segura de reconstrução de calendário/tabela/estatísticas.
- Detalhes técnicos: `docs/LEAGUE_LOADING.md`.


- remove integralmente a música padrão anterior (`football.mp3` e `menu_01.m4a` a `menu_05.m4a`) e passa a usar somente as 11 faixas OGG fornecidas para o projeto;
- mantém `AudioManager` como único player e adiciona estado de faixa atual, seleção manual e comando de próxima música, preservando shuffle/loop e playlist personalizada;
- extrai a interface navegável da playlist para `menu_music_player_card.dart`, evitando ampliar ainda mais `audio_settings_screen.dart`;
- reorganiza `career_arrival_screen.dart` para integrar melhor a matéria ao azul-grafite e eliminar o grande vazio entre conteúdo e botão, preservando dados reais da carreira e a flag de primeira entrada;
- atualiza testes de áudio/onboarding e impede `tool/generate_audio_assets.py` de recriar a playlist M4A antiga;
- a evolução de áudio herdada da 0.1.1.74 continua preservada; a 0.1.1.75 eleva o estado atual para `CareerState` schema 12 e SQLite v3, mantendo IDs, saves, controllers e o Match Engine único.

## Estado funcional da release 0.1.1.73

- corrige o único teste estrutural restante mostrado pelo GitHub Actions da 0.1.1.72, depois de 245 testes já terem passado;
- atualiza `editor_experience_test.dart` para acompanhar a modularização atual do editor, validando navegação no arquivo principal, `_save`/`showEditorNotice` em `club_editor_import_actions.dart` e o `AlertDialog` central em `editor_feedback_dialog.dart`;
- não reintroduz `_showSaveConfirmation`, não altera código funcional, UI, `CareerState` schema 11, SQLite v2, IDs, saves ou Match Engine.

## Estado funcional da release 0.1.1.72

- corrige os nove warnings `invalid_use_of_protected_member` apontados pelo `flutter analyze` no GitHub Actions da 0.1.1.71;
- mantém `club_editor_import_actions.dart` separado, mas remove chamadas diretas ao `State.setState` de dentro da extension;
- adiciona `_updateEditorState` em `_ClubEditorScreenState`, fazendo a mutação de estado ocorrer novamente dentro de um membro válido da subclasse de `State`;
- preserva integralmente UI, importação/restauração/salvamento, `CareerState` schema 11, SQLite v2, IDs, saves e Match Engine.

## Estado funcional da release 0.1.1.71

- Central de Carreiras remove o botão Continuar e a edição por save; cada save é um card acionável com escudo, colocação atual, próximo jogo e lixeira direta com confirmação personalizada;
- cabeçalho inicial usa logo arredondada, subtítulo `Carregar jogo salvo` e rodapé `Tática Manager Beta 2.0` ligado à Central de Diagnóstico;
- técnicos que não possuem aparência própria recebem identidade visual determinística baseada no perfil/ID, evitando faces idênticas sem adicionar campos obrigatórios ao save;
- Central de Edição passa a se chamar `Editar dados do jogo`, mantém clubes em tela própria, inclui tutorial interno, ações compactas para pacote/Padrão/escudos e confirmações antes de restaurações;
- feedback de importação/salvamento deixa o snackbar claro no rodapé e usa diálogo central personalizado; confirmações de pacote usam margem lateral mínima;
- editor de técnicos reorganiza ações, coloca `Exportar dados` e `Padrão` lado a lado e exige confirmação para restaurar a base;
- Configurações exibe quatro modelos de bola diretamente na tela e o preview compartilha o mesmo renderer visual usado durante a partida;
- Central de Diagnóstico passa a organizar erros, contexto/origem e stack trace e registra também falhas capturadas de abertura/criação/exclusão de carreira e operações do editor;
- arquivos grandes de edição foram separados em componentes/parts menores, preservando arquitetura, `CareerState` schema 11, SQLite v2, IDs, saves, Match Engine e Flame somente visual.


## Estado funcional da release 0.1.1.70

- corrige os dois testes estruturais que falharam no GitHub Actions da 0.1.1.69, depois de 238 testes já terem passado;
- atualiza o teste do editor de aparência para o agrupamento atual `TRAÇOS DO ROSTO`, mantendo verificações de Olhos, Sobrancelhas, recorte horizontal e zoom;
- atualiza o teste da Central de Carreiras para acompanhar `career_hub_screen.dart`, `career_hub_info_links.dart` e `club_editor_screen.dart`, preservando editor padrão e por save;
- não altera código funcional, visual, CareerState schema 11, saves, IDs, controllers ou Match Engine.

## Estado funcional da release 0.1.1.69

- troca a base quase preta do aplicativo por azul-grafite em camadas e mantém o verde como acento, incluindo a Home para evitar áreas ainda excessivamente escuras;
- compacta os cards de formação e clubes, amplia a presença dos escudos e remove pesquisa/filtros da seleção de técnicos;
- reorganiza aparência do técnico em grupos reutilizáveis, remodela a assinatura do contrato e adiciona apresentação editorial da chegada com dados reais da carreira;
- adiciona aceite inicial de Termos de Uso, Política de Privacidade interna e links de Sobre/Como funciona/Termos/Privacidade/Edição/Configurações na Central de Carreiras;
- reduz a duração visual para 1, 2 ou 3 minutos por tempo, com escolha durante a criação e migração de leitura dos presets antigos 4/6/8 para 1/2/3;
- usa `app_meta` já existente para preferências globais, aceite legal e flag da apresentação, sem alterar o banco SQLite v2 nem o `CareerState` schema 11;
- preserva IDs persistentes, saves existentes, controllers e Match Engine; Flame continua apenas representando a partida.

## Estado funcional da release 0.1.1.68

- corrige o único lint `use_null_aware_elements` do GitHub Actions em `management_dashboard_widgets.dart`, usando o elemento null-aware `?trailing` exigido pelo Dart atual;
- revisa preventivamente a etapa de testes e restaura `AppInfo.recentReleases` para exatamente três itens, conforme protegido por `app_info_test.dart`;
- não altera visual, navegação, gameplay, `CareerState` schema 11, IDs, saves ou Match Engine.

## Estado funcional da release 0.1.1.67

- corrige o erro `dot_shorthand_undefined_member` em `LiveMatchController`, removendo um `.where` duplicado e solto após a contagem de substituições;
- importa explicitamente `formation.dart` e `tactic.dart` no Dia de Jogo para disponibilizar `FormationTypeX.label` e `PressingX.label`;
- remove o import não utilizado do domínio financeiro e a variável local `budget` sem uso, eliminando os dois warnings restantes do log;
- não altera o visual da 0.1.1.66, regras de gameplay, `CareerState` schema 11, IDs, saves ou Match Engine.

## Estado funcional da release 0.1.1.66

- audita a reformulação visual da 0.1.1.65 e diferencia melhor conteúdo informativo de conteúdo acionável;
- Dia de Jogo liga posição, forma, moral, condição, pressão e formação aos módulos já existentes; o estádio do confronto também abre a tela correspondente;
- Contratos permite filtrar tocando no resumo e os cards da Base abrem o perfil do jogador por toda a área útil;
- Finanças conecta Estádio, folha salarial/Contratos e Transferências/Mercado, remove o efeito de card dentro de card em Patrocínios e dá retorno visível ao Mercado quando aberto como módulo secundário;
- tema/AppBar e acentos de clubes muito escuros recebem tratamento de contraste; o Estádio corrige o texto sobre a cena e alinha a disponibilidade das obras ao menor valor entre orçamento reservado e caixa atual;
- preserva `CareerState` schema 11, IDs persistentes, saves, controllers e Match Engine; nenhuma regra foi movida para Flame.

## Estado funcional da release 0.1.1.65

- reformula visualmente Contratos, Categoria de Base, Departamento Médico, Estádio, Dia de Jogo e Finanças usando somente dados e ações já implementados;
- separa os novos painéis em componentes reutilizáveis, evitando concentrar centenas de linhas adicionais nas telas principais;
- deixa o Estádio mais vivo com cena noturna animada em `CustomPaint`, iluminação, arquibancadas, gramado e densidade visual vinculada aos níveis reais da infraestrutura, sem mover regras para a UI;
- corrige substituições ilimitadas: `LiveMatchController` impõe cinco trocas por partida e bloqueia o retorno de jogador já substituído; `MatchScreen` e o sheet exibem/antecipam o limite;
- preserva `CareerState` schema 11, IDs persistentes, saves, engines existentes e Flame apenas como representação da partida.

## Estado funcional da release 0.1.1.64

- corrige os três erros de análise estática do editor de escudos, disponibilizando `ClubIconValidator`, `base64Encode` e `base64Decode` para os arquivos `part` da Central de Edição;
- preserva integralmente o importador de packs, `iconBase64`, CareerState schema 11, IDs, saves, Match Engine e workflow.

## Estado funcional da release 0.1.1.63

- Home substitui os quatro indicadores esportivos por saldo, orçamento de transferências, receitas e despesas do mês usando os dados financeiros existentes;
- cabeçalho mantém apenas o e-mail ao lado do técnico; preparação passa para o card do próximo jogo e o botão externo fica somente como Avançar/Abrir partida;
- confiança usa informações reais do estádio no lugar da forma recente; classificação e artilheiros ficam compactos/lado a lado quando há largura; Notícias & Destaques ganha tela própria;
- pacote completo `.tmpack`/`.tmclubs` deixa explícita a importação conjunta de clubes, jogadores, técnicos e escudos por IDs permanentes; o pack somente de escudos continua disponível;
- áudio da partida encerra efeitos, ambiente e narração no fim/saída e `MatchScreen.dispose` não consulta mais `ref`, reduzindo risco de chiado residual;
- preserva CareerState schema 11, IDs, saves e Match Engine.

## Estado funcional da release 0.1.1.62

- adiciona pack separado de escudos `tatica-manager-logos` v1, importável em `.tmlogos`/JSON pela Central de Edição;
- cada escudo é associado exclusivamente ao `Club.id` permanente, com suporte a packs parciais e prévia antes da aplicação;
- reutiliza `ClubIconValidator` e altera somente `iconBase64`, preservando nomes, elencos, técnicos, estádio, uniformes, schema 11, saves e Match Engine.

## Estado funcional da release 0.1.1.61

- alinha três testes estruturais revelados pelo GitHub Actions ao estado funcional atual, sem alterar produção;
- criação do técnico valida `País`, Finanças valida `Salários`/`Patrocínios` e a Home valida avatares nos widgets modulares;
- preserva CareerState schema 11, saves, IDs, Match Engine e workflow sem alterações.

## Estado funcional da release 0.1.1.60

- corrige os dois warnings `unused_element_parameter` introduzidos pela Home premium, removendo parâmetros `padding` nunca utilizados em Notícias e Rankings;
- preserva exatamente o layout da Home 0.1.1.59, seus dados reais, atalhos e responsividade;
- mantém CareerState schema 11, saves, IDs, Match Engine e workflow sem alterações.

## Estado funcional da release 0.1.1.59

- remodela a Home seguindo a referência premium com cabeçalho de clube/técnico, quatro indicadores, próxima partida, confiança/forma, faixa de avanço, notícias, classificação e artilheiros;
- todos os cards usam dados reais já existentes na carreira e preservam atalhos/rotas anteriores;
- separa a nova composição em widgets de Home menores, sem controller novo ou regra de negócio paralela;
- mantém CareerState schema 11, saves, IDs, Match Engine e workflow.

## Estado funcional da release 0.1.1.58

- remove o import redundante de `dart:ui` em `diagnostic_service.dart` que fazia o `flutter analyze` falhar no GitHub Actions;
- preserva o funcionamento da Central de Diagnóstico, áudio, saves, schema 11, Match Engine e workflow.

## Estado funcional da release 0.1.1.57

- corrige o `argument_type_not_assignable` apontado pelo GitHub Actions em `AudioFileStore`, mantendo cópia sequencial em chunks e sem materializar músicas inteiras em memória;
- atualiza o repositório oficial em README, handoff, prompt de continuação, documentação histórica e metadados para `https://github.com/adriedsonlemoz/Tatica-Manager`;
- preserva `CareerState` schema 11, saves, IDs, Match Engine e workflow atual.

## Estado funcional da release 0.1.1.56

- remove feedback tátil de interface, navegação, cards e eventos normais; somente gol/contra pode vibrar, respeitando `GameSettings.haptics`;
- antecipa a leitura das preferências de áudio durante o splash e serializa o carregamento da playlist no `AudioManager` singleton;
- remodela Finanças com resumo, receitas/despesas, evolução do saldo e seções expansíveis usando os dados financeiros já persistidos;
- criação de carreira passa a começar por `Escolha seu técnico`, sem exigir cidade/estado;
- `ManagerProfile` ganha ID estável e campos profissionais, e `ClubIdentityPack` v3 passa a transportar técnicos no mesmo formato do editor;
- Central de Edição recebe Técnicos com criar/editar/importar/exportar/restaurar, reutilizando aparência e foto existentes;
- `CareerState` passa ao schema 11 e migra saves schema 10 gerando banco de técnicos sem trocar IDs de clube/jogador, sem alterar Match Engine.

## Estado funcional da release 0.1.1.54

- importação múltipla de músicas passa a copiar cada arquivo sequencialmente por stream, sem acumular bytes completos em memória;
- tela de áudio preserva o `GameController` enquanto montada e não usa `ref` durante `dispose`;
- adiciona Central de Diagnóstico persistente com erros Flutter/Dart, checkpoints, última saída Android, crash nativo e exportação TXT;
- mantém schema 10, IDs persistidos, saves, Match Engine e workflow de CI.

## Estado funcional da release 0.1.1.53

- atualiza somente dois testes antigos da Caixa de Entrada que ignoravam as propostas comerciais iniciais;
- idempotência e tombstone passam a localizar a mensagem testada por ID e preservam as três mensagens legítimas de patrocinadores;
- não altera código funcional, Match Engine, schema 10 ou saves da 0.1.1.52.

## Estado funcional da release 0.1.1.52

- corrige os dois erros `undefined_method` do GitHub Actions restaurando o import do `MatchPhasePanel` já existente;
- elimina o lint `prefer_if_null_operators` de `Stadium.copyWith` sem mudar resultado;
- preserva integralmente a transmissão, Match Engine, schema 10 e saves da 0.1.1.51.

## Estado funcional da release 0.1.1.51

- câmera 2D suave acompanha bola/timeline com recentralização gradual, zoom contextual e a mesma perspectiva em replay;
- campo e atores recebem profundidade leve, sombras, vinheta, pulso do protagonista e trajetórias discretas;
- controles principais são Pausar, Simular, Tática, Trocar e Áudio; duração visual pode ser 4, 6 ou 8 minutos;
- simulação apenas avança a timeline já calculada; outros jogos usam o Match Engine existente uma vez e acompanham o mesmo minuto;
- narração inicia filtrada em lances importantes e oferece Todos, Importantes e Meu time;
- áudio limpo, cooldown, ambiente baixo e ducking reduzem sobreposição; narração falada continua desligada por padrão;
- `CareerState` permanece no schema 10 e os novos campos possuem fallback retrocompatível.

## Estado funcional da release 0.1.1.50

- seis orçamentos departamentais persistidos, limitados pelo caixa e reiniciados ao trocar de clube/temporada;
- Estádio com nome/ingresso editáveis, demanda por preço, obras reais, negociação, arquibancadas e áreas desbloqueáveis;
- propostas comerciais com valor, duração, bônus, objetivo, condições, expiração, aceite, recusa e contraproposta;
- naming rights altera o nome visível sem perder o original; Caixa de Entrada abre Finanças;
- `CareerState` schema 10 lê saves schema 9 sem alterar IDs, transferências ou Match Engine.

## Estado funcional da release 0.1.1.49

- a playlist padrão atual usa 5 faixas OGG navegáveis no mesmo `AudioManager`; `somdenavegamenu.mp3` permanece como som de toque/navegação;
- novas preferências iniciam em 1x e com narração desligada; vibração reage na apresentação a eventos como trave, gol e cartões;
- aviso de validação da carreira é central/temático; bola possui quatro estilos e movimento ocioso discreto;
- editor do técnico mantém prévia fixa e aceita foto normalizada; Clubes usa País > Campeonato > Série > Clubes;
- Contratos mostra foto e oferece atalhos -10%, pedido, +10% e +20%; zonas da classificação ficam no rodapé;
- preserva schema 9, IDs, saves antigos, separação de controladores e Match Engine.

## Estado funcional da release 0.1.1.48

- atualiza `player_avatar_identity_test.dart` para validar a composição modular atual da Central de Mercado (`market_screen.dart` + `market_components.dart` + `PlayerAvatar`);
- atualiza `transfer_ui_structure_test.dart` para validar `showIncomingTransferOfferDialog` na Home e em Propostas recebidas, em vez de textos literais removidos pela modularização;
- não altera código funcional, UI, schema 9, saves, IDs, regras de transferência ou Match Engine.

## Estado funcional da release 0.1.1.47

- release corretiva do CI: escapa `R$` nas strings constantes dos filtros do Mercado;
- adiciona import explícito de `ManagerCareerHistoryEntry` no `ManagerCareerEngine`;
- normaliza a receita de hospitalidade do Estádio para `int`;
- preserva integralmente o schema 9, saves, IDs e todas as funcionalidades da 0.1.1.46.

## Estado funcional da release 0.1.1.46

- Central de Mercado com cinco áreas (Buscar, Observação, Negociações, Propostas recebidas e Histórico), scouting progressivo e negociação persistente por dias;
- parcelas de transferências negociadas comprometem o orçamento total, pagam entrada na assinatura e liquidam obrigações futuras pelo avanço da carreira;
- Categoria de Base persistente com promoção preservando `Player.id`; Departamento Médico usa lesão/condição/fadiga reais do jogador;
- Caixa de Entrada persistente deriva eventos da carreira sem duplicá-los e mantém referências acionáveis para jogador, clube, partida, proposta e negociação;
- Home, classificação, perfil de clube, calendário e estatísticas compartilham navegação e exibem informações mais completas;
- `CareerState` está no schema 9; campos novos possuem fallback vazio para saves schema 8, sem reescrever IDs persistidos;
- escudos personalizados são renderizados com proporção preservada e fundo neutro/transparente, sem aplicar a cor do clube atrás da imagem.

- preparação mostra os titulares antes dos indisponíveis e reutiliza `LineupEngine.autoSelect` para sugerir a melhor equipe;
- a Home possui transição curta ao avançar o dia e abre `MatchDayPresentationScreen` ao alcançar uma partida;
- `LeagueEngine` usa cadência configurável entre rodadas, com `competitionId` e horário persistidos no `MatchFixture`;
- Escalação usa campo mais alto, banco agrupado por setor e área separada de inelegíveis;
- substituição ao vivo mantém o relógio pausado até a escolha voltar da sheet e ser aplicada pelo `LiveMatchController`, que re-simula o restante pelo Match Engine;
- `CareerState.currentSchemaVersion = 8` e `ManagerCareerState` persiste passagens, emprego/desemprego e propostas com fallback para saves antigos;
- `ManagerCareerEngine` concentra reputação, vagas e mudanças de clube; `LeagueCatchUpEngine` resolve rodadas que ficaram no passado durante período sem clube.

## Regra número 1: não recomeçar nem converter novamente

Este projeto já foi refeito do zero em Flutter. Não voltar para React/Capacitor e não iniciar um novo projeto paralelo. Continue sobre a arquitetura existente.

Antes de alterar qualquer arquivo:

1. Leia este documento.
2. Leia `README.md`.
3. Leia `docs/PROMPT_CONTINUACAO_IA.md`.
4. Leia as documentações específicas em `docs/` relacionadas à área que será modificada.
5. Inspecione o código atual antes de propor refatoração.

## Arquitetura atual

A lógica do jogo é separada da interface. Flutter não deve conter regras de negócio importantes dentro das telas, e Flame não deve decidir o resultado da partida.

```text
lib/
├── app/
│   ├── state/
│   │   ├── career_controller.dart
│   │   ├── game_controller.dart
│   │   ├── live_match_controller.dart
│   │   ├── transfer_controller.dart
│   │   └── providers.dart
│   └── widgets/
├── core/
│   ├── database/
│   ├── platform/
│   ├── save/
│   ├── theme/
│   └── utils/
├── data/
├── domain/
├── features/
├── game/
│   ├── career/
│   ├── club/
│   ├── contract/
│   ├── cpu/
│   ├── finance/
│   ├── league/
│   ├── lineup/
│   ├── match/
│   ├── morale/
│   ├── player/
│   ├── season/
│   └── transfer/
└── main.dart
```

### Controladores

- `CareerController`: listar, criar, abrir e excluir carreiras/saves; carregar/salvar pacotes de identidade e coordenar migração de IDs legados ao acessar saves.
- `GameController`: sessão da carreira ativa, escalação, tática, persistência consolidada e virada de temporada.
- `LiveMatchController`: partida atual, alterações ao vivo, substituições, conclusão da rodada e consequências pós-jogo.
- `TransferController`: compra, venda, renovação e coordenação com finanças/contratos.

Evite transformar novamente `GameController` em um controlador gigante.

### Match Engine

O antigo motor monolítico já foi dividido. Preserve essa separação:

```text
lib/game/match/engine/
├── match_engine.dart
├── match_strength_calculator.dart
├── match_probability_calculator.dart
├── match_player_selector.dart
├── match_event_generator.dart
├── match_timeline_generator.dart
├── match_statistics_calculator.dart
└── match_trajectory_generator.dart
```

`match_engine.dart` deve permanecer principalmente como orquestrador.

## Fluxo de carreira atual

Fluxo desejado:

```text
Splash/Bootstrap
→ Central de Carreiras (editar/importar banco completo opcional)
→ Nova carreira
→ Perfil/origem do técnico
→ Competição e clube
→ Formação
→ Mentalidade, pressão e ritmo
→ Assinatura visual do contrato
→ Home da carreira
```

A Central de Carreiras suporta múltiplos saves. Não reintroduzir um único save global fixo. O banco padrão pode ser editado/importado antes de criar a carreira; cada save também possui edição isolada pelo menu **Editar banco da carreira**.

A criação usa quatro etapas: perfil/origem, competição/clube, formação/mentalidade e pressão/ritmo. Uniformes, estádio, escudo e jogadores são dados editáveis do banco e não devem carregar lógica da partida.

## Pontos já corrigidos recentemente

- `0.1.1.44`: corrige a expulsão por segundo amarelo dentro do Match Engine, impede participação/substituição posterior, substitui os principais sons e navegação, deixa música desligada por padrão e evolui Classificação, Finanças, patrocinadores e Estádio com campos retrocompatíveis.
- `0.1.1.43`: atualiza o teste de integração visual de avatares para a composição atual `SquadScreen → PlayerCard → PlayerAvatar`; a UI e a lógica permanecem inalteradas.
- `0.1.1.42`: corrige o import de `PlayerPositionX` em `lineup_pitch.dart`, removendo o bloqueio de `flutter analyze` da tela de Escalação sem mudança funcional.

Na linha `0.1.1.x` foram tratados:

- sobreposição do botão **Começar carreira** sobre o texto inferior;
- conteúdo coberto pela navegação inferior;
- tela visual de assinatura do contrato antes de entrar na carreira;
- reforço de fullscreen/immersive no Android;
- fluxo de negociação com valor mínimo e contraproposta;
- impacto financeiro de transferências e salário mensal;
- manifesto previsível para o AL Sistemas;
- versionamento sincronizado entre release, Android, ZIP e CI;
- modularização do `GameController` e do `MatchEngine`;
- calendário diário persistido no save e preparação pré-jogo;
- indisponibilidade por lesão, suspensão e baixa condição;
- primeiro tempo, intervalo, segundo tempo e resumo pós-jogo ampliado;
- Sobre / Novidades, contato e apoio via Pix nas Configurações.
- novo ícone oficial com Adaptive Icon Android e catálogo AppIcon iOS;
- correção do build release com Java/Kotlin alinhados em JVM 17;
- venda pelo Elenco refeita como proposta da CPU com confirmação e valores formatados;
- compra e renovação em diálogos centralizados, sem feedback preso ao rodapé;
- histórico de temporadas e revisão antes da virada de ano;
- GitHub Actions publica somente o APK versionado; `pubspec.lock` não é disponibilizado como Artifact.
- calendário mensal, notícias diárias, janelas de transferências, alertas de contratos e eventos de partida mais claros.
- ciclo de vida de contratos centralizado, com vencimento idempotente, jogadores livres sem duplicação e reconciliação ao abrir saves.
- clubes padrão fictícios com IDs neutros permanentes; editor completo de clube/estádio/uniformes/ícone/jogadores; importação comunitária v2.
- migração automática dos IDs legados de clubes em saves antigos, preservando IDs de jogadores e referências da carreira.
- banco comunitário v2 com estádio, três uniformes, ícone, elencos, jogadores livres e edição detalhada de atletas; `tatica-manager-players` v1 importa elencos isolados; estado transitório da carreira é preservado ao editar saves.
- criação de carreira reorganizada em componentes menores, com seleção em duas colunas no caminho Países > Brasil > Liga > Série A > Clubes; cards exibem escudo, nome, overall calculado sobre os 18 melhores atletas, estrelas e orçamento.
- perfil do técnico ampliado com apelido, idade inicial, nacionalidade e local de nascimento; `managerHistory` registra um retrato por temporada e a idade progride de forma derivada.
- importação de escudos reforçada com PNG/JPG/WebP, até 256 KiB, dimensões de 32 a 1024 px e proporção máxima 2:1; validação existe na UI e no engine.
- correção dos cinco lints que bloqueavam `flutter analyze` no CI da 0.1.1.14; parâmetros descartados usam wildcards e acesso nullable foi simplificado.
- correção dos seis erros de análise estática da 0.1.1.17 em `editor_experience_test.dart`: strings com `R$` usam raw string e ASCII usa `ascii.encode` de `dart:convert`.
- correção do lint restante da 0.1.1.18 em `editor_experience_test.dart`: removido import redundante de `dart:typed_data`, já coberto por `package:flutter/services.dart`.
- correção do único teste restante da 0.1.1.19: o diálogo de escudo volta a exibir explicitamente `32–1024 px`, alinhado ao validador e ao teste de UI.
- mercado CPU orientado por carências de posição, com agentes livres e transferências entre CPUs usando os mesmos TransferEngine/ContractEngine e sem movimentar automaticamente atletas do clube do usuário.
- mercado CPU ampliado com notícias em CareerEvent, venda estratégica, concorrência por alvos e proteção de caixa/folha sem alterar GameController ou schema do save.
- propostas recebidas da CPU pelo elenco do usuário são acionáveis no mesmo `CareerEvent`: aceitar, recusar e contrapropor; nenhuma venda do usuário ocorre sem aceite explícito.
- o mercado usa a lista de clubes da carreira e IDs opacos, sem depender de prefixo `br-club-*`, Série A ou quantidade fixa de 20 clubes; regras específicas de competição devem entrar pela camada de competições quando forem implementadas.
- correção dos três lints `unnecessary_non_null_assertion` apontados pelo GitHub Actions da 0.1.1.24 em `cpu_market_test.dart`, sem mudança na lógica do mercado.
- correção dos oito testes revelados após o analyzer da 0.1.1.26 passar: fixtures de propostas agora usam comprador compatível com o atleta, preservando o teto salarial; notícias priorizam contratação de destaque quando há overall elevado.
- identidade visual inicial dos jogadores com `PlayerAvatarIdentity` determinístico por `Player.id` e `PlayerAvatar` reutilizável; Elenco, Perfil, Mercado, negociações e notícias exibem rostos sem alterar saves, GameController, mercado ou Match Engine.
- partida ao vivo modernizada com HUD/placar compacto fora da rolagem, narração contínua e notificações para todos os `MatchEventType`, substituições com avatares, cinco ajustes táticos acessíveis e `MatchPitchGame` enfileirando/representando trajetórias sem conhecer o Match Engine ou usar `Random`.
- campo 2D horizontal em proporção 105:68 dentro do modo retrato; `MatchPitchGame` converte apenas a representação `x=1-y / y=x`, deixando coordenadas, timeline e regras do Match Engine intactas.
- a partida 2D avançada agora inclui mergulho visual do goleiro, comemorações em grupo, pênalti com preparação específica, bola na trave como evento real do Match Engine, replay de trave/pênalti defendido, transições de intervalo/fim e estádio/torcida animados; Flame continua apenas encenando a timeline.
- sistema de áudio modular em `app/audio` + `core/audio`, com 5 faixas OGG de menu, faixa atual/seleção/próxima música, efeitos de interface e partida, controles independentes, suporte a arquivos do aparelho e resolução de efeitos por `MatchEvent`; o Match Engine não conhece nem dispara áudio.
- narração falada opcional por TTS do aparelho em `MatchNarrationService`, com volume próprio e frases derivadas apenas dos eventos relevantes; posse/passes não são falados e o Match Engine permanece sem dependência de áudio/TTS.
- `GameSettings.sound` foi preservado como chave geral legada; as novas preferências ficam em `AudioSettings` com defaults compatíveis, sem exigir migração destrutiva do save.
- preferência de validação em aparelho: acumular mudanças e testar APKs em blocos maiores, evitando solicitar instalação a cada microrelease; CI e validações locais continuam obrigatórios quando disponíveis.
- Elenco e Escalação compartilham avaliação de posição/status: `starterIds` mantém a ordem dos slots, OVR efetivo vem do `LineupEngine`, cards exibem forma/condição/cartões e `PlayerAvatar` usa foto personalizada privada quando existir, com fallback procedural. Esses componentes são a base planejada para Categoria de Base, Centro Médico e Centro de Treino.

O CI da `0.1.1.28` foi confirmado verde em 25/08/2026, incluindo `flutter analyze`, testes e build release. A `0.1.1.29` não foi baixada/validada separadamente em aparelho; suas mudanças foram absorvidas pela linha 0.1.1.30+ e continuam presentes na 0.1.1.37. O GitHub Actions da `0.1.1.33` chegou ao `flutter analyze` e revelou cinco bloqueios: dois lints `prefer_initializing_formals` em `PlayerAvatar`, referência a `Club.city` inexistente, extensão `FormationType.label` sem import no pré-jogo e um import não utilizado em Configurações. A `0.1.1.35` corrigiu esses cinco pontos. A `0.1.1.36` adicionou o áudio base. A `0.1.1.37` acrescenta narração falada opcional por TTS e precisa de validação no próximo CI/aparelho porque o ambiente local desta entrega não possui Flutter. O CI da `0.1.1.7` também havia sido confirmado verde em 24/08/2026: 21 testes passaram e o APK release foi gerado. O log ainda exibiu avisos não fatais sobre Built-in Kotlin futuro e `Already watching path`; a `0.1.1.8` mantém o modo Kotlin já validado e reduz o file watching do Gradle no runner.

Esses pontos ainda devem ser validados no APK real em aparelho físico. Não assuma que uma correção visual está concluída sem testar o build.

## Persistência e saves

A persistência usa SQLite. O projeto já suporta múltiplas carreiras e possui migração da estrutura anterior.

Ao alterar entidades persistidas:

- preserve compatibilidade de saves sempre que possível;
- crie migração explícita quando a estrutura mudar;
- mantenha IDs de clubes estáveis;
- não dependa de nomes visíveis como chave persistente;
- adicione teste de serialização/save-load.

## Versionamento obrigatório

A fonte canônica da versão visível é `VERSION`.

Padrão de release solicitado pelo projeto:

```text
0.1.1.109
```

Não usar o antigo padrão visível `0.1.0+3`.

Arquivos relevantes:

- `VERSION` — fonte canônica da release visível;
- `app.json` — metadados externos e versão sincronizada;
- `pubspec.yaml` — versão SemVer compatível com Flutter e build inteiro crescente;
- Android — `versionName` igual à release visível e `versionCode` igual ao build do `pubspec.yaml`;
- iOS — versão/build sincronizados pelo utilitário quando a estrutura está presente;
- workflow — valida o APK antes de publicar o Artifact.

Para esta release:

```text
release/versionName: 0.1.1.199
versionCode:         200
pubspec:             0.1.1+200
```

A próxima alteração/entrega normalmente deve virar `0.1.1.200` e usar um `versionCode` maior que 200.

Nunca altere somente o nome do ZIP para simular uma versão nova.

Antes de empacotar qualquer nova release, confirme também que `flutter analyze` não possui lints; avisos tratados como erro no CI bloqueiam testes e build mesmo quando não afetam a lógica do jogo.

Para uma nova release, atualize `VERSION` e o build em `pubspec.yaml`, depois use:

```bash
python3 tool/versioning.py sync
python3 tool/versioning.py verify
```

O arquivo `al-sistemas.json` foi removido na 0.1.1.109 e **não deve ser recriado**. Ferramentas e automações do projeto devem usar `VERSION`, `app.json` e `pubspec.yaml`.

## CI obrigatório antes de considerar uma entrega pronta

O workflow deve executar:

```text
version verify
→ validação/configuração da plataforma Android versionada
→ restauração de caches Flutter/Pub/Gradle
→ flutter pub get (gera pubspec.lock quando ainda ausente)
→ flutter analyze
→ flutter test
→ flutter build apk --release
→ validação do versionName/versionCode do APK
→ upload dos quatro APKs em Artifacts independentes
→ publicação dos quatro APKs e update.json no Releases apenas na main assinada
```

Uma alteração não deve ser chamada de concluída se `analyze`, `test` ou `build apk` estiverem falhando.


### Lockfile

`flutter pub get` pode gerar/atualizar `pubspec.lock` dentro do workspace de build. Esse arquivo faz parte da resolução de dependências do projeto, mas **não deve ser publicado como Artifact**. O GitHub Actions publica os quatro APKs em Artifacts independentes; update.json acompanha apenas a distribuição oficial no Releases.

## Testes existentes

Atualmente existem testes para:

- configuração da nova carreira;
- refatoração dos controladores;
- calendário diário, descanso mínimo e 38 rodadas;
- disponibilidade de jogadores;
- Match Engine modular;
- serialização/save-load;
- transferências, venda por proposta da CPU, renovação e finanças;
- histórico e virada de temporada;
- metadados de versionamento;
- recursos de ícone Android/iOS e integridade das artes-fonte.
- avanço diário/notícias e limite de crescimento do feed;
- janelas de transferências e bloqueio no controlador;
- calendário/classificação e navegação pré-jogo;
- apresentação de eventos com nomes completos;
- política de Artifact somente APK;
- desgaste pós-jogo baseado nos participantes reais.

Arquivos:

```text
test/career_setup_test.dart
test/career_creation_ui_test.dart
test/club_identity_test.dart
test/club_editor_ui_test.dart
test/controller_refactor_test.dart
test/league_schedule_test.dart
test/season_calendar_test.dart
test/multi_season_calendar_test.dart
test/player_availability_test.dart
test/match_engine_refactor_test.dart
test/serialization_smoke_test.dart
test/transfer_finance_test.dart
test/season_history_test.dart
test/transfer_ui_structure_test.dart
test/versioning_metadata_test.dart
test/android_ci_infrastructure_test.dart
test/app_icon_assets_test.dart
test/daily_career_events_test.dart
test/transfer_window_test.dart
test/calendar_and_standings_ui_test.dart
test/pre_match_navigation_test.dart
test/match_event_presentation_test.dart
test/match_participation_fatigue_test.dart
test/contracts_ui_test.dart
test/contract_lifecycle_test.dart
test/artifact_policy_test.dart
test/audio_system_test.dart
test/player_avatar_identity_test.dart
test/live_match_visual_experience_test.dart
```

Sempre adicione ou ajuste testes quando mudar regra de negócio.

## Próximas prioridades recomendadas

1. Validar a `0.1.1.110` no GitHub Actions com analyzer, testes e build release; o log anterior já confirmou analyzer limpo e 282/283 testes aprovados antes desta correção.
2. Em aparelho, gravar uma partida completa e validar aceleração/frenagem, pênaltis, retorno à formação e estabilidade dos nomes em 60 e 120 Hz.
3. Exercitar avanço diário, partida do usuário, jogos CPU, mercado e contratos para confirmar que a Série A atual continua no caminho completo do Match Engine.
4. Quando entrar uma segunda competição real, implementar estado competitivo por competição (calendário/classificação/rodada/estatísticas) antes de ativá-la como liga completa simultânea.
5. Manter a seleção de ligas imutável após o início do save até existir reconstrução segura de calendário, tabela, resultados e estatísticas.
6. Resolver posteriormente a keystore release persistente; até lá, preservar o fallback já documentado e o `applicationId`.

## Regras de manutenção

- Preferir arquivos pequenos e responsabilidade única.
- Não colocar regras de negócio em widgets.
- Não duplicar cálculos entre tela e engine.
- Não alterar IDs persistentes sem migração.
- Não atualizar dependências para beta/dev sem motivo.
- Usar versões estáveis compatíveis das dependências.
- Não criar imagens/ícones/splash sem solicitação explícita.
- Não apagar funcionalidades existentes para simplificar uma correção.
- Não declarar algo corrigido apenas porque o código parece correto; validar no CI e, para UI, no aparelho.

## Documentação histórica útil

- `docs/PROMPT_MESTRE.txt`
- `docs/ETAPA_1.md`
- `docs/CARREIRAS_E_ESTADO.md`
- `docs/REFATORACAO_CONTROLLERS.md`
- `docs/REFATORACAO_MATCH_ENGINE.md`
- `docs/CLUB_IDENTITIES.md`
- `docs/RELEASE_0.1.1.24.md`
- `docs/RELEASE_0.1.1.23.md`
- `docs/RELEASE_0.1.1.22.md`
- `docs/CPU_MARKET.md`
- `docs/RELEASE_0.1.1.21.md`
- `docs/RELEASE_0.1.1.18.md`
- `docs/RELEASE_0.1.1.17.md`
- `docs/RELEASE_0.1.1.16.md`
- `docs/RELEASE_0.1.1.15.md`
- `docs/RELEASE_0.1.1.14.md`
- `docs/RELEASE_0.1.1.13.md`
- `docs/RELEASE_0.1.1.8.md`
- `docs/RELEASE_0.1.1.7.md`
- `docs/RELEASE_0.1.1.6.md`
- `docs/RELEASE_0.1.1.5.md`
- `docs/RELEASE_0.1.1.4.md`
- `docs/RELEASE_0.1.1.3.md`

Use o histórico para entender decisões, não para restaurar arquitetura antiga que já foi substituída.
