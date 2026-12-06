# Tática Manager 2

Reconstrução do Tática Manager em Flutter + Dart, com foco mobile-first, modo retrato, interface esportiva premium e partida 2D com Flame.

Repositório oficial: https://github.com/adriedsonlemoz/Tatica-Manager

**Release atual:** `0.1.1.199`
**Android versionCode:** `200`

## Fonte oficial de versão

A versão visível da release é definida pelo arquivo `VERSION`. O `tool/versioning.py` usa esse valor como fonte canônica, mantém os demais metadados sincronizados e o CI falha quando encontra divergência.

Arquivos de identificação/versionamento incluídos no projeto:

- `VERSION` — fonte canônica da versão visível (`0.1.1.199`);
- `app.json` — identidade externa do aplicativo;
- `pubspec.yaml` — manifesto Flutter, com versão SemVer compatível (`0.1.1+200`);
- Android — plataforma versionada no repositório, com `versionName 0.1.1.199` e `versionCode 200`;
- iOS — catálogo `AppIcon.appiconset` com todos os tamanhos já versionado; a estrutura Xcode completa será sincronizada quando a plataforma iOS for adicionada;
- GitHub Actions — valida a versão embutida no APK antes de publicar o Artifact.

> O Flutter/Dart usa SemVer no `pubspec.yaml`. O quarto componente da release visível permanece em `VERSION`, enquanto o número após `+` é usado como build/versionCode Android. Para `0.1.1.199`, o pubspec é `0.1.1+200`; a próxima entrega normalmente será `0.1.1.200`.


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

## Correção do CI — 0.1.1.177

O workflow Gerar APK 115 da versão 0.1.1.176 passou na análise estática sem problemas e aprovou 419 de 420 testes. A única falha foi `transfer_ui_structure_test.dart`, que proíbe `ScaffoldMessenger.of` no perfil do jogador. A confirmação da opção de compra de empréstimo foi extraída para `player_market_dialogs.dart`; o resultado usa `showGameNotice`, com sucesso ou falha conforme o retorno real do controlador. A compra continua condicionada à confirmação e usa o mesmo `TransferController.exerciseLoanOption`. O teste original foi preservado e ampliado com verificações da delegação e do aviso. Nenhuma alteração no motor, saves, SDK 36, assinatura, atualizador ou workflow.

Validação local: inspeção das condições do teste estrutural, sincronização de versão, verificação dos ícones e integridade do ZIP. Flutter/Dart indisponíveis neste ambiente; a nova versão ainda precisa passar na análise estática, testes e geração de APK no CI. Os 419 testes aprovados referem-se à versão anterior.

Próxima etapa: após aprovação do CI, expansão dos campeonatos em outro chat, na versão 0.1.1.178, versionCode 179. As pendências de mercado da 0.1.1.175 permanecem; testes integrados aprovados na versão anterior não substituem balanceamento em uso real.

## Correção do CI — 0.1.1.176

Correção pontual do workflow Gerar APK 114: `flutter analyze --no-pub` encerrou com código 1 por seis ocorrências de `curly_braces_in_flow_control_structures` em quatro arquivos Dart. Foram adicionadas as chaves aos blocos condicionais, sem modificar condições, retornos, exceções ou valores. Regras de mercado, contratos, finanças, saves, SDK 36, assinatura, atualizador e workflow preservados.

Validação local: comparação textual das alterações, metadados e integridade dos ícones e do ZIP. Flutter/Dart indisponíveis neste ambiente; análise estática completa, testes Dart (incluindo cinco temporadas) e geração dos APKs ainda precisam passar no CI.

Planejamento histórico da 0.1.1.176: expansão dos campeonatos após aprovação do CI. A 0.1.1.177 foi necessária para corrigir o teste do workflow 115. As pendências de mercado da 0.1.1.175 permanecem.

## Auditoria do mercado — 0.1.1.175

Auditoria de encerramento da fase de transferências: compras facultativas da CPU no vencimento passam a preservar três folhas dos pré-contratos e consultar a folha recalculada após outras movimentações do dia. A reposição de entressafra também desconta essa margem. Teste integrado ampliado para cinco campeonatos (2026–2030, 1.900 partidas previstas), com registros de compras CPU, pré-contratos, empréstimos, proteção de vagas, unicidade de vínculos/parcelas, conservação salarial e conciliação contábil. Teste de regressão da opção CPU e atualização da expectativa obsoleta de três notas de release. Sem execução Dart/Flutter neste ambiente; não afirmar que o balanceamento foi aprovado. Sem alteração de schema, recursos, regras de janela ou Gemini.

Planejamento original da 0.1.1.175: expansão dos campeonatos após aprovação do CI. A 0.1.1.176 foi usada para corrigir o workflow 114; a 0.1.1.177 corrigiu o teste do workflow 115; expansão prevista a partir da 0.1.1.178, versionCode 179, após aprovação do CI. Pendências do mercado: multas rescisórias automáticas, negociação personalizada de cláusulas e contrapropostas de empréstimo, comissões próprias de empréstimos, trilha permanente de retornos/conversões e balanceamento confirmado.

## Central de transferências e contratos — 0.1.1.174

Central de transferências com cabeçalho compacto, janela visível e painel financeiro separado, consultando caixa, reservas, orçamento, folha, pré-contratos e vagas no motor existente. Busca dentro da lista, mantida ao trocar de aba, filtros avançados e por posição, ordenação por qualidade (padrão existente), nome ou idade, contagem e limpeza de filtros. Histórico com controles roláveis; contratos com busca por nome/posição, ordenação por vencimento/nome/salário e filtro de vencimento pelos indicadores existentes, sem barra duplicada. Áreas seguras nas telas e folhas modais do mercado. Oculta ação de contraproposta de empréstimo que não executava negociação; não implementa nova regra. Sem alterações no motor financeiro, regras de transferências, saves, recursos, workflow ou Gemini. Testes estruturais adicionados, ainda não executados no Flutter; validação visual em dispositivo e balanceamento multitemporada pendentes.

Próxima: 0.1.1.175, versionCode 176 — auditoria final, correções e testes integrados; expansão dos campeonatos somente em outro chat após estabilização.

## Histórico global e observação — 0.1.1.173

Histórico global consultável com busca por jogador, clube ou operação e filtro do próprio clube. Compras diretas da CPU após a rodada passam a gerar registros concluídos persistentes, deduplicados pelo ID da notícia, sem novos débitos ou reservas. Negociações novas registram nome do atleta e data efetiva da conclusão; registros legados usam a data da proposta explicitamente identificada. Pré-contratos são exibidos pelo início previsto; compras CPU antigas aparecem quando a notícia ainda está disponível. Observação pode ser encerrada e relatórios completos deixam de acumular dias; contraproposta gerada na tentativa de execução recebe novo prazo de cinco dias. Não há reconstrução de negócios antigos apagados, nem trilha independente de retornos e conversões de empréstimo ou reposições automáticas de entressafra. Três testes Dart adicionados, ainda não executados. Sem mudança do schema SQLite. Gemini adiado.

Próxima: 0.1.1.174, versionCode 175 — reformulação da interface de transferências e contratos; 175 auditoria e testes. Expansão dos campeonatos em outro chat.

## Contratos e comissões — 0.1.1.172

Contratos novos e renovados registram luvas totais, comissão de 5% incluída, cláusula de referência de saída (duas vezes o valor de mercado na assinatura, limitada a R$ 1 bilhão) e bônus por vitória de 1% do salário mensal por participante não emprestado. Agências fictícias estáveis por ID do atleta. A cláusula limita a exigência de preço da CPU, sem liberar automaticamente o atleta nem remover as proteções esportivas. Transferências permanentes centralizam o débito das luvas no motor; a CPU paga duas folhas nas compras diretas e novas propostas permanentes ao usuário, respeitando caixa e reservas. Pacotes negociados de valor zero continuam válidos. Compras de empréstimos não geram taxa nova. Pré-contratos preservam comissão e luvas já pagas, termos novos definidos na ativação. Contratos legados ativos não recebem encargos retroativos; JSON compatível sem migração SQLite. Bônus lançado em folha no caixa de ambos os clubes conforme participantes e resultado, com proteção de partida já registrada; não incluído nas projeções fixas. Três testes Dart adicionados, não executados por falta do SDK. Multas de rescisão unilateral, negociação personalizada das cláusulas, comissão específica em empréstimos e revisão do balanceamento continuam pendentes.

Próxima: 0.1.1.173, versionCode 174 — histórico global, olheiros e negociações; 174 interface; 175 auditoria e testes. Expansão dos campeonatos somente em outro chat após estabilização.

## Mercado CPU, empresários e olheiros — 0.1.1.171

Empréstimos CPU–CPU com opção ou obrigação de compra, usando a mesma execução de empréstimos e parcelas; revisão nos dias 8 e 22 das janelas, até um negócio por revisão e dois por receptor por temporada. Atletas de até 28 anos, excedentes e úteis ao receptor, com proteção de posições, vagas, pré-contratos e caixa reservado. Taxa de um salário, 75% da folha no receptor, cláusula pelo valor de mercado; obrigação apenas se houver carência numérica e capacidade financeira, senão opção. Histórico persistido; central do usuário filtra negócios de terceiros, noticiados no arquivo da carreira. Pré-contratos consideram interesse no destino e registram comissão de 5% dentro do pacote de duas folhas já cobrado (sem débito adicional), legado assume zero. Relatório completo mostra estatísticas atuais, nota, jogos aptos sem atuar e estimativa de interesse; painel rolável. Quatro testes de regressão adicionados, não executados por ausência de Flutter/Dart. Sem alteração de schema SQLite. Empresários com identidade própria, comissões nas demais operações, histórico global navegável e reforma geral da interface continuam pendentes. Gemini adiado.

## Valorização e comportamento — 0.1.1.170

Correção dos nove lints do workflow 111; valor de mercado revisto a cada cinco participações conforme notas recentes (−2,5% a +3,5%) e na virada conforme evolução técnica, idade e potencial. Contador de jogos aptos sem atuar persistido no JSON, padrão zero em saves antigos, reinício ao atuar, mudar de clube ou iniciar temporada. Após cinco jogos sinaliza busca por espaço no perfil; peso adicional nas vendas CPU, sem remover proteções esportivas. Interesse de transferência permanente considera diferença de reputação, moral, listagem e oportunidades; salário mínimo pode subir em destinos menos desejados. CPU usa o mesmo piso ao buscar alvos de outros clubes e ao gerar propostas ao usuário. Não modifica dinheiro, salários vigentes, cláusulas assinadas nem o schema SQLite. Quatro testes Dart adicionados, ainda não executados. Empréstimos CPU-CPU com cláusulas, comportamento em pré-contratos, empresários, olheiros e interface ampla continuam pendentes. Gemini adiado.

## Planejamento e pré-contratos da CPU — 0.1.1.169

Pré-contratos autônomos da CPU de julho a dezembro, inclusive em dias sem partida e na entressafra. O mesmo motor valida salários, luvas, vaga e caixa; somente despesas do clube do usuário entram no seu livro-caixa. Notícias registram acordos, inclusive perda futura de jogador do usuário. Planejamento projeta vencimentos, retornos, obrigações de compra e pré-contratos; não presume renovação ou exercício de opção. A CPU protege três salários mensais dos reforços já acordados nas decisões de compra, renovação e geração/revalidação de propostas; isso é margem de decisão, não débito antecipado. Carência numérica exige posição primária, prioridades sem candidatos viáveis permitem outras posições e o mercado reavalia utilidade antes da execução. Renovações priorizam carência, qualidade e potencial; venda de emprestado é bloqueada e veterano caro com reposição equivalente recebe maior prioridade de venda. Sem novo esquema de save. Limites provisórios: até dois pré-contratos CPU por revisão, dois por clube por temporada, uma assinatura por clube por revisão, revisão nos dias 1, 8, 15, 22 e 29. Cinco testes de regressão adicionados; Flutter/Dart, compilação e balanceamento multitemporada pendentes. Empréstimos CPU-CPU com cláusulas, comportamento e valorização aprofundados, empresários e interface ainda pendentes. Gemini adiado.

## Pré-contratos e vagas futuras — 0.1.1.168

Pré-contrato disponível ao usuário a partir de 1º de julho para atletas de outro clube com vínculo até dezembro, inclusive fora da janela. Salário e duração validados pelo motor contratual, luvas de dois salários pagas na assinatura (sem taxa ao clube), exigência de caixa livre para três folhas projetadas. Acordo persistido com histórico; ativa após expiração na virada do ano, sem segunda cobrança. Bloqueia transferências, empréstimos e renovações conflitantes; saves antigos sem acordos permanecem compatíveis. Vagas comprometidas incluem jogadores do elenco, cedidos com retorno possível e pré-contratos; obrigação válida não reserva retorno. Limite aplicado às compras, empréstimos, base e reposição CPU; reposição emergencial abaixo do mínimo jogável e acordos legados são honrados. CPU gera propostas ao usuário com opção de compra para atletas úteis de até 28 anos, e obrigação quando necessidade urgente, abordagem ambiciosa e capacidade financeira permitem; preço inicial igual ao valor de mercado. Revalidação da obrigação na aceitação e assinatura. Não gera ainda pré-contratos autônomos pela CPU nem empréstimos CPU-CPU com cláusulas. Em saves inconsistentes, acordo não ativável é cancelado sem estorno automático; não há remoção de vínculo vigente nem criação de dinheiro. Projeção salarial futura exibida no mercado, sem antecipar cobrança mensal no financeiro. Cinco testes Dart novos, não executados sem Flutter/Dart.

## Cláusulas de compra — 0.1.1.167

Cláusulas de empréstimo: opção facultativa exercida pelo usuário no perfil antes do vencimento, sem reserva de compra até o exercício; obrigação de compra reserva caixa e verba desde a proposta e cria parcela persistente no ato da assinatura. Na maturidade o vínculo se torna definitivo, com dívida pendente se faltar caixa. A CPU avalia opção recebida na maturidade, mas ainda não gera propostas com cláusulas. Preço mínimo para cedente CPU: valor de mercado; salário definitivo fixado na proposta, contrato até o fim do segundo ano após a compra. Cláusulas acordadas podem ser executadas fora das janelas normais. Taxa, folha compartilhada e saves legados preservados, sem migração de schema. Cinco testes Dart adicionados, não executados neste ambiente sem SDK. Pré-contratos, reserva de vagas para retorno, geração de cláusulas pela CPU e balanceamento multitemporada pendentes. Gemini permanece adiado.

## Empréstimos e folha compartilhada — 0.1.1.166

Empréstimos: salário contratual preservado, percentual do receptor persistido e folha efetiva recalculada a partir dos vínculos a cada estado/carregamento. Saves anteriores assumem 100% no receptor. Taxa única compromete caixa e verba nas propostas abertas e movimenta os dois clubes na conclusão, com lançamento no livro-caixa do usuário. A Central permite pedir empréstimos de atletas elegíveis, escolher participação salarial e prazo dentro do contrato; CPU pode oferecer 75% e analisa excedentes. A CPU cedente exige 50% ou taxa equivalente a dois salários nas propostas do usuário. Sem retroatividade e sem nova tabela de banco. Testes Dart adicionados, não executados por falta do SDK no ambiente. Opção/obrigação de compra, pré-contratos, capacidade futura após retorno e balanceamento seguem pendentes.

## Reforma do mercado — 0.1.1.165

Primeira etapa da reforma do mercado: validade de cinco dias para respostas e acordos, encerramento de propostas ao fechar a janela ou mudar o vínculo, IDs únicos por tentativa, revalidação de caixa e orçamento reservado, teto esportivo/financeiro da CPU, proteção de alvos em negociação e conclusão de empréstimos com validação do prazo e caixa. Sem mudança de schema. Flutter/Android e balanceamento de múltiplas temporadas pendentes.

## Validação integrada da economia — 0.1.1.164

Correções da virada: parcelas liquidadas em 1º de janeiro pertencem ao ano da data de pagamento; orçamentos são conciliados após partidas e na inicialização da nova temporada. Última partida simulada pela CPU pode fechar a temporada sem perder receitas nem cobrar o dia duas vezes. Teste integrado de duas temporadas (760 jogos no motor real, mercado CPU, despesas diárias, parcelas, premiações e serialização) verifica conciliação do livro-caixa e limites de orçamento. Testes Flutter ainda pendentes; não há afirmação de balanceamento comprovado, nem mudanças retroativas ou de schema.

## Auditoria das parcelas — 0.1.1.163

Parcelas de transferência são deduplicadas por ID, priorizando registros já pagos. Vencimentos válidos são processados por data e ID; parcelas sem caixa permanecem pendentes (outras parcelas disponíveis podem ser pagas). Valores não positivos, IDs vazios e pagamentos ao próprio clube não movimentam caixa. Reservas, previsão e entressafra usam a mesma deduplicação. Transferências para o próprio clube são rejeitadas. Sem ajuste retroativo de saldos; registros conflitantes com o mesmo ID mantêm o primeiro, salvo se houver registro pago. Testes Flutter pendentes.

## Patrocínios e previsão de caixa — 0.1.1.162

Patrocínios: cotas inteiras por rodada, sem duplicação de categorias ativas; bônus segue G4/5º–10º, conforme texto das novas propostas. Previsão de 30 dias: média recente de receitas recorrentes (inclui meses vazios após o primeiro registro), folha e custo operacional atuais por dia e parcelas de saída vencidas ou a vencer. Vendas, prêmios, obras e luvas não são tratados como recorrentes; recebíveis de transferências não são antecipados. Estimativa não garante receitas, não prevê calendário de partidas ou despesas extraordinárias futuras. Sem alteração do schema ou retroatividade. Testes Flutter pendentes.

## Custos mensais e equilíbrio da bilheteria — 0.1.1.161

Custos operacionais do estádio passam de cobrança por rodada para competência diária do custo mensal, inclusive na entressafra, para usuário e CPU. Demanda por ingressos muito caros deixa de ter piso artificial de 52%, evitando maximizar bilheteria apenas com preço extremo. Sem retroatividade ou alteração do schema; calibragem integral de múltiplas temporadas e Flutter pendentes.

## Receitas do estádio e correção do CI — 0.1.1.160

Corrige o lint do workflow 109. Estacionamento e museu passam a gerar lançamentos distintos no caixa em jogos como mandante, incluindo competições adicionais. Sem cobrança ou crédito retroativo; categorias novas são serializadas por nome. Testes de regressão adicionados, pendentes no Flutter.

## Recuperação financeira da CPU — 0.1.1.159

Revisão semanal da CPU quando o caixa livre fica abaixo de três folhas mensais: lista até um excedente por revisão, com teto de três listados e proteção do elenco mínimo, posições, atletas-chave, emprestados e negociações abertas. Recrutamento dá preferência moderada a listados e exclui emprestados. Nenhum crédito ou redução salarial artificial; a venda depende do mercado. Testes de regressão e exercício contábil isolado de 24 meses adicionados, ainda não executados no Flutter.

## Correções do CI e proteção de caixa — 0.1.1.158

Corrige os dois lints do workflow 108. Renovações da CPU preservam três folhas mensais após as luvas e compromissos; atletas emprestados não são renovados pelo clube receptor. Concilia diariamente a verba de transferências de todos os clubes com o caixa livre, preservando a parcela já reservada para propostas abertas. Sem alterar saldo, obrigações, schema ou motor de partidas. Testes de regressão adicionados; Flutter/Android ainda pendentes.

## Base opcional e otimização — 0.1.1.157

Base comunitária experimental Brasileirão 2026 integrada como opção explícita no editor padrão (20 clubes, 480 atletas, atributos e valores simulados, sem escudos reais ou técnicos reais). Mantém banco fictício original e saves existentes; exige confirmação e salvar. Músicas OGG reduzidas, 15 locuções em OGG mono, ícone de interface 512 px, artes-fonte e efeitos de campo WAV preservados. Conciliação diária de verbas departamentais com caixa livre; reduz limites proporcionalmente sem cancelar obrigações nem repor verbas automaticamente. Flutter/Android ainda pendentes.

## Premiações e receitas variáveis — 0.1.1.156

Premiação simulada da Série A na virada da temporada (R$ 2 a 12 milhões por posição, para os 20 clubes); TV por partida principal entre R$ 250 e 500 mil conforme torcida e classificação. Prêmios entram no caixa, não na verba de transferências, e são excluídos da previsão mensal de receitas. Alerta de caixa livre negativo no avanço diário, no máximo uma vez por clube/mês. Sem alteração de schema ou retroatividade; valores de jogo, não oficiais. Testes Flutter pendentes.

## Finanças na virada de temporada — 0.1.1.155

Virada de temporada: salários dos dias saltados, vencimentos de parcelas e retorno de empréstimos são processados. Reposição normal da CPU exige luvas e três folhas mensais de reserva; o clube do usuário não recebe reforços normais automáticos. Exceção emergencial de elenco mínimo 16 e goleiro (até 30 atletas), sem luvas e com salário de R$ 2.000/mês. Verba de transferências limitada ao caixa menos parcelas. Sem retroatividade ou novo schema.

## Controle de caixa e mercado CPU — 0.1.1.154

Mercado CPU e obras respeitam caixa reservado para parcelas e propostas; orçamentos exibem limites efetivos sujeitos ao caixa compartilhado. Não há desconto retroativo nem mudança de schema. A conciliação acumulada e as consequências de insolvência continuam pendentes.

## Folha por calendário e compromissos — 0.1.1.153

A 0.1.1.153 cobra salários diariamente no avanço do calendário, proporcional aos dias do mês, para todos os clubes, sem retroatividade. Reservas de caixa consideram parcelas não pagas e propostas abertas pelo valor integral; compras e renovações revalidam o caixa na conclusão. A reserva é lógica, não uma conta separada. Intervalo saltado entre temporadas, mercado automático CPU e conciliação departamental ainda precisam de revisão.

## Artifacts independentes e economia — 0.1.1.152

- Um Artifact por ABI; download individual, inclusive sem assinatura persistente.
- Finanças de partidas processadas para mandante e visitante, incluindo CPU; datas reais do calendário.
- Sem retroatividade ou alteração de schema. Salários ainda por rodada e livro-caixa detalhado apenas do clube acompanhado.

## Correção do workflow 105 — 0.1.1.151

- Remove `android-actions/setup-android@v3`, que tenta instalar o pacote legado `tools`.
- Usa `tool/setup_android_sdk.sh` para localizar e validar o SDK instalado e instalar apenas os componentes necessários, quando ausentes.
- Sincroniza testes de interface com os ajustes da 0.1.1.150.

## Interface e correção do workflow — 0.1.1.150

- Menu Mais e Configurações com letras e ícones maiores; configurações com rolagem natural.
- Cinco atalhos na Home, sem duplicar Elenco da navegação inferior.
- Escalação usa a altura disponível; redução da margem inferior do Elenco.
- Configuração explícita das ferramentas do Android SDK no CI, corrigindo `sdkmanager: command not found` (workflow 104).

## Distribuição AL Sistemas — 0.1.1.149

- Pacote Android `alsistemas.taticamanager`, SDK 36.
- Workflow Gerar APK: ARM32, ARM64, x86_64 e universal; Releases oficiais somente com assinatura persistente.
- Central Atualizações consulta `update.json` da release mais recente; veja [distribuição](docs/DISTRIBUICAO_ANDROID.md).
- A instalação anterior tem outro identificador; dados locais não migram automaticamente.

## Locução oficial sem fallback — 0.1.1.148

- garante que os eventos da partida usem somente as 15 locuções WAV oficiais;
- remove o fallback silencioso para a voz TTS do Android, que podia fazer a narração parecer a antiga;
- converte as locuções para WAV PCM 16-bit, 48 kHz estéreo para melhorar compatibilidade de reprodução;
- mantém a narração antiga completamente fora dos eventos oficiais: se um arquivo falhar, o evento fica sem fala em vez de trocar de voz;
- mantém os novos efeitos de estádio e não altera o Match Engine.

## Correção do Build 100 — 0.1.1.147

- corrige o único teste que falhou no workflow 100: `app_info_test.dart`, depois de 344 testes aprovados;
- mantém `AppInfo.recentReleases` com exatamente três itens, preservando o contrato da tela Sobre / Novidades;
- adiciona a 0.1.1.147 no topo e conserva 0.1.1.146 e 0.1.1.145 como histórico recente;
- não altera os 15 arquivos de locução, os efeitos de partida, a mixagem, o Match Engine, saves, placares ou regras do jogo.

## Locução oficial da partida — 0.1.1.146

- integra 15 falas geradas pelo usuário em uma mesma voz masculina para início, cartões, falta, pênalti, defesa, trave, substituição, lesão, gols, intervalo, segundo tempo e fim de jogo;
- separa a chamada de gol do mandante e do visitante usando o lado real do evento já informado pela partida, sem alterar o Match Engine;
- normaliza os clipes em WAV mono 24 kHz, com recorte de silêncio e fades curtos para evitar cliques, mantendo volume consistente sobre o ambiente;
- reproduz as falas por `just_audio` em um player dedicado, permitindo voz e efeitos simultâneos sem substituir a torcida ou os sons de campo;
- mantém o TTS do Android apenas como fallback caso um asset de locução não possa ser carregado;
- amplia o ducking da torcida nos eventos mais longos para a nova locução continuar inteligível até o fim.

## Áudio de partida renovado — 0.1.1.145

- substitui o ambiente contínuo anterior por uma faixa de estádio gerada pelo usuário, tratada em WAV 48 kHz e preparada com costura de loop para reduzir cortes e artefatos de compressão;
- integra novos efeitos tratados de chute, bola na trave, defesa do goleiro, gol e pênalti defendido sem alterar o Match Engine nem a ordem dos eventos;
- mantém os demais efeitos existentes quando os clipes novos não ficaram suficientemente isolados, evitando trocar sons por trechos ambíguos;
- reduz o ambiente de 18% para 16% do volume efetivo da partida, mantendo torcida ao fundo e liberando espaço para efeitos e narração;
- preserva personalização de sons, opção de áudio limpo, TTS, músicas do menu e controles existentes.

## Elenco organizado e menu ajustado — 0.1.1.144

- organiza a listagem do Elenco em Goleiros, Defensores, Meio-campistas e Atacantes, mantendo todos os grupos na mesma tela e respeitando busca, filtro e ordenação;
- substitui a posição repetida sob o nome pela idade persistida do atleta e por sua situação atual, sem retirar as colunas POS, GER e Cartões;
- dá prioridade visual a lesões e suspensões na própria linha e também sinaliza condição física baixa e fadiga alta a partir dos dados reais existentes;
- compacta o resumo superior do clube sem remover escudo, nome, temporada, reputação, saldo ou orçamento de transferências;
- reduz a reserva inferior do menu Mais após o item Configurações, sem criar destinos ou ampliar os cards;
- não altera perfil do jogador, Match Engine, saves, regras disciplinares, recompensas, finanças ou orçamento dos clubes.

## Polimento visual orientado por vídeo — 0.1.1.143

- faz a transmissão ao vivo ocupar a altura disponível e amplia responsivamente a quantidade de lances úteis na narração;
- cria um estado visual explícito de fim de jogo, sem exibir `PAUSADO` ao mesmo tempo, remove os comandos já indisponíveis e mantém narração, estatísticas e ação de resumo;
- aumenta a margem de colisão entre etiquetas de jogadores para evitar nomes visualmente colados em regiões congestionadas do campo;
- reorganiza a disciplina do perfil em uma grade responsiva de duas colunas, evitando quatro textos comprimidos na mesma linha;
- faz o card de prioridades do Auxiliar técnico acompanhar apenas a altura do conteúdo e preserva as ações principais no rodapé da composição;
- compacta os atalhos do menu Mais sem remover destinos ou descrições;
- não altera Match Engine, placares, probabilidades, recompensas, persistência, finanças nem o layout da Home.

## Correção do analyzer do polimento — 0.1.1.142

- corrige os erros do workflow 95 no `flutter analyze`;
- substitui `StateProvider` por `NotifierProvider`, seguindo o padrão atual do Riverpod 3 e preservando o bloqueio contra múltiplos toques no Avançar Dia;
- restaura o import explícito de `showGameNotice` usado ao abrir notícias sem destino de navegação;
- corrige o parêntese excedente no teste estrutural da apresentação inicial da carreira;
- não altera interface, Match Engine, recompensas, finanças ou regras de carreira da 0.1.1.141.

## Polimento visual e avisos globais — 0.1.1.141

- move avisos para um host global acima do Navigator e faz recompensas interromperem notificações comuns, com entrada deslizante pelo topo e retorno ordenado da fila anterior;
- elimina a sobreposição inferior antiga da Home e mantém o som de confirmação somente no aviso prioritário de recompensa;
- define hierarquia tipográfica central e remove textos estáticos menores que 10 px, com reforço em cards de jogadores, painéis e informações secundárias;
- impede toques repetidos no Avançar Dia e mantém a tela de processamento visível por pelo menos 1,5 segundo, sem duplicar o som de navegação;
- reorganiza Dia de Jogo em composição fixa e responsiva, sem rolagem vertical;
- persiste o estado lido/não lido das notícias, mostra o selo `NOVA` e diferencia contraste, borda e peso visual;
- centraliza e moderniza a primeira apresentação da carreira, preservando escudo, técnico, clube, competição e exibição única;
- não altera Match Engine, resultados, valores de PM, finanças ou orçamento dos clubes.

## Correção do teste de recompensas — 0.1.1.140

- corrige o único teste que falhou no workflow 93, depois de o `flutter analyze` concluir sem problemas;
- informa ao segundo cálculo do teste que o marco global de 10 partidas já foi pago, reproduzindo o registro permanente existente no SQLite real;
- preserva a regra de derrota: paga somente os 5 PM de conclusão e encerra a sequência de vitórias;
- não altera o serviço, os valores, a persistência, a interface ou qualquer regra do jogo.

## Correção do provider de recompensas — 0.1.1.139

- corrige o único erro do `flutter analyze` registrado pelo workflow 92;
- mantém a verificação em tempo de execução que reutiliza o repositório SQLite quando ele também implementa `RewardRepository`;
- torna explícita a conversão aceita pelo tipo de retorno do provider e preserva o fallback em memória usado pelos testes que substituem apenas `CareerRepository`;
- não altera valores, saldo, histórico, banco, IDs, notificações, partidas, temporadas ou finanças.

## Recompensas globais do Manager — 0.1.1.138

- adiciona uma carteira global de Pontos de Manager (PM) no SQLite, independente dos saves e totalmente separada de caixa, orçamento de transferências e salários dos clubes;
- centraliza os valores e o cálculo de partida, resultado, sequências, marcos globais, conclusão de temporada, objetivo da diretoria e título da liga;
- grava o resultado da carreira e o evento de recompensa na mesma transação, usando uma chave única por carreira e partida/temporada para impedir pagamento ao reiniciar, repetir ou recarregar;
- mostra o saldo em um indicador compacto na Home e na Central de Carreiras, sem criar card grande ou rolagem adicional;
- adiciona a tela Recompensas com carteira, desafios reais, sequência da carreira atual e histórico contendo origem, valor, data, ID relacionado e saldo após a operação;
- exibe o detalhamento de PM no pós-jogo e uma notificação integrada de “Recompensa concluída”; objetivos confirmados no encerramento da temporada usam a mensagem “Objetivo concluído”;
- mantém conquistas especiais, copas, promoções e utilização de PM preparadas, mas sem conceder recompensas enquanto essas condições ou conteúdos não existirem de forma real no jogo;
- inicia a carteira em zero na migração, sem tentar premiar retroativamente partidas antigas que não possuem registro idempotente de recompensa.

## Correção dos rótulos do auxiliar — 0.1.1.137

- corrige os quatro erros `undefined_getter` do workflow 90;
- importa diretamente as extensões que fornecem os rótulos de formação, mentalidade, pressão e ritmo à tela do Auxiliar técnico;
- preserva integralmente a IA de treinamento, as recomendações e as regras do Match Engine da versão anterior.

## Auxiliar técnico e treino assistido — 0.1.1.136

- adiciona um Auxiliar técnico acessível em Mais e pela tela de Táticas, com composição fixa e responsiva no padrão azul-grafite do jogo;
- implementa IA local e determinística que lê condição, fadiga, lesões, suspensões, cartões, potencial, calendário, adversário e força dos setores;
- recomenda plano de treino, formação, titulares e os cinco parâmetros táticos já usados pelo Match Engine;
- permite aplicar as recomendações em um toque, mantendo a decisão com o usuário;
- oferece treino automático recalculado a cada dia e modo manual com foco e intensidade persistidos no save;
- integra a carga de treino à recuperação, fadiga e moral dos titulares sem criar um Match Engine paralelo nem decidir resultados;
- eleva o schema da carreira para 16 com migração automática de saves antigos para o plano equilibrado;
- corrige o único teste obsoleto do workflow 89, que ainda exigia o título removido “INELEGÍVEIS / INDISPONÍVEIS”; o analyzer já havia passado e os outros 314 testes estavam aprovados.

## Transmissão legível e disciplina integrada — 0.1.1.135

- mantém placar, campo, timeline, comandos, estatísticas e narração na mesma tela, sem rolagem vertical, com adaptação proporcional para aparelhos menores;
- usa a formação real, acompanha a fase da jogada, separa jogadores próximos e mantém micro movimentos contextuais sem mover a bola parada artificialmente;
- reduz a poluição de nomes: ao vivo aparecem jogador ativo, envolvidos e atletas próximos da bola; na pausa, todos podem ser identificados;
- melhora hierarquia do placar, evento sobre o campo, contraste dos uniformes nas estatísticas e cartões separados por equipe;
- mostra cartões, risco de suspensão e suspensão ativa na Escalação, no Elenco e no perfil do jogador, sempre pela competição da próxima partida;
- uniformiza os modais da partida no fundo azul-grafite e preserva integralmente probabilidades, resultados e regras do Match Engine.

## Correção do analyzer do campo dinâmico — 0.1.1.134

- corrige o único aviso fatal do log 87, substituindo a comparação nula redundante pelo valor anulável já aceito pelo renderer;
- não altera regras, posições, animações, probabilidades nem o resultado das partidas;
- preserva integralmente as cinco melhorias visuais da 0.1.1.133 e libera o pipeline para continuar até os testes e o APK.

## Campo ao vivo mais dinâmico — 0.1.1.133

- usa no renderer os onze pontos da formação real de cada time, incluindo os oito esquemas já existentes no jogo;
- ancora a posse ao vivo na estatística do Match Engine, absorve gradualmente os eventos apresentados e elimina extremos causados por uma única jogada;
- mantém o bloco de cada equipe acompanhando a bola e o domínio sem desfazer a formação após cada lance;
- reduz as etiquetas passivas, prioriza os participantes da jogada e impede sobreposição entre os nomes exibidos;
- aumenta bola, áreas, redes e profundidade dos gols e aplica aproximação suave somente em finalizações, defesas, pênaltis, gols e replay.

## Correção do teste da simulação CPU — 0.1.1.132

- atualiza a asserção estrutural antiga que ainda exigia o resolvedor agregado de partidas em segundo plano;
- protege o comportamento atual: todas as partidas CPU usam o único `MatchEngine`, geram eventos completos e permitem substituições automáticas;
- não altera regras, resultados ou interface e preserva o `flutter analyze` aprovado no log 85.

## Correção do analyzer no cartão amarelo — 0.1.1.131

- remove o uso redundante de `?.` e a comparação nula inalcançável depois que o jogador já foi validado;
- elimina os três avisos fatais do log 84 sem mudar probabilidade, motivo ou aplicação dos cartões;
- mantém a análise visual do campo fora desta correção técnica para evitar alterações de interface sem validação do design.

## Simulação de partidas mais realista — 0.1.1.130

- corrige os imports que impediam o analisador Flutter de compilar as telas de técnico;
- calcula força de ataque, meio, defesa e goleiro com atributos relevantes, sem descartar overall, condição, fadiga, moral e posição;
- gera volume de gols e finalizações conforme confronto, tática e placar, com reação após os 55 minutos;
- recalibra faltas, amarelos, vermelhos e lesões, agora vinculados a função, atributos, pressão e carga física;
- faz a CPU usar bônus discreto do técnico, trocar jogadores em partidas simuladas e registrar eventos completos também em competições de segundo plano.

## Confiabilidade da carreira, diretoria e CPU — 0.1.1.129

- torna o commit da carreira seguro: a sessão ativa só muda após a confirmação da gravação local e falhas ficam registradas no diagnóstico;
- preserva payloads de saves V1 que não puderem ser migrados em uma área de recuperação, sem apagá-los silenciosamente;
- cria meta anual e confiança persistentes da diretoria, calculadas por reputação, tabela e caixa já existentes;
- técnicos CPU passam a definir formação e estilo tático de seus clubes nas simulações, sem alterar o Match Engine;
- amplia o feed recente para 120 eventos e arquiva até 400 notícias antigas persistidas;
- adiciona verificação explícita de formatos de competição antes de ativá-los, mantendo copas/grupos bloqueados até regras reais existirem.

## Notícias ampliadas e perfis de técnicos — 0.1.1.128

- adiciona prévias da partida, panorama semanal da tabela e reportagens após jogos usando apenas resultados e dados reais da carreira;
- substitui os técnicos padrão repetidos por perfis fictícios, variados e completos;
- melhora a escolha e o perfil do técnico com origem, contrato, experiência, estilo e situação atual;
- preserva a geração existente de jogadores, que já usa nomes fictícios, atributos, potencial, contrato e visual com seed estável.

## Retorno do pré-jogo e setores do elenco — 0.1.1.127

- restaura o botão de voltar quando Escalação é aberta pelo pré-jogo;
- organiza banco e elenco por setores e mantém indisponíveis separados na paginação compacta;
- corrige os dois testes restantes do log 81 sem adicionar rolagem.

## Correção do analyzer no campo compartilhado — 0.1.1.126

- corrige o import da extensão de posição usada pelo campo compacto compartilhado entre Escalação e Táticas;
- elimina o único erro do log 80 sem alterar design, dados ou regras do jogo.

## Escalação integrada ao novo design — 0.1.1.125

- aplica à aba **Escalação** o mesmo campo compacto e a mesma linguagem visual da tela de Táticas;
- remove o título interno grande e mantém o cabeçalho padrão do aplicativo;
- preserva formação, autoescalação, troca de titulares e perfis dos jogadores;
- pagina banco e elenco para manter a página principal sem rolagem vertical.

## Calendário, Táticas e Configurações redesenhados — 0.1.1.124

- refaz **Calendário** com cabeçalho do clube, abas Mês/Agenda/Resultados, calendário mensal, compromissos paginados e resumo, usando somente fixtures e eventos persistidos;
- refaz **Táticas** com campo vertical, titulares, banco, formação e os cinco controles já usados pelo Match Engine, sem inventar Instruções ou Bolas paradas;
- refaz **Configurações** em tela fixa com áudio, vibração, velocidade, duração, bola, perfil, carreira, novidades, contato e apoio;
- conecta a velocidade 1x/2x/4x ao relógio visual da partida sem modificar resultado, estatísticas ou regras do Match Engine;
- mantém as três páginas principais sem rolagem e usa redução responsiva apenas quando a altura disponível é menor.



## Correção dos testes de Finanças e Transferências — 0.1.1.123

- restaura seções expansíveis funcionais de **Estádio** e **Patrocínios** dentro dos detalhes financeiros, sem reintroduzir rolagem na tela principal;
- mantém o painel compacto de Finanças e reaproveita os módulos reais de estádio, patrocínios e orçamentos já existentes;
- registra a renovação contratual com a data do estado atualizado da carreira (`next.currentDate`), preservando a consistência temporal do livro-caixa;
- corrige os 3 testes restantes do log 77; o analyzer já estava limpo e 291 testes já passavam antes desta correção.

## Limpeza final do analyzer em Finanças — 0.1.1.122

- remove duas asserções `!` redundantes no cálculo visual de saldo projetado em `finances_dashboard_components.dart`, sem alterar os valores ou a regra de projeção;
- remove `_FinanceExpansion`, widget privado sem referências que permaneceu após a compactação da tela de Finanças;
- elimina os três warnings registrados no log 76, que eram tratados pelo workflow como falha de `flutter analyze`;
- não altera Transferências, contratos, salários, orçamento, caixa, saves, Match Engine ou regras do jogo.

## Correção do build de Finanças e Transferências — 0.1.1.121

- corrige o fechamento de `FinanceBalanceOverview` em `finances_dashboard_components.dart`, que fazia todos os widgets seguintes serem analisados como declarações internas e gerava centenas de erros em cascata;
- adiciona o import explícito de `CareerState` em `finances_screen.dart`, necessário para os painéis de detalhes e folha salarial;
- adiciona o import explícito de `TransferOperationResult` no arquivo principal de Mercado, tornando o tipo disponível ao `part` da Central de Negociações;
- remove o aviso de cascade desnecessário na ordenação da tela de Contratos;
- não altera regras de compra, venda, renovação, empréstimo, reservas de orçamento, contratos, salários, finanças, saves ou Match Engine.


## Transferências centralizadas e Finanças compactas — 0.1.1.120

- centraliza compra, venda, renovação e empréstimo em uma única lista persistida de **Negociações**; aceite de bases nunca altera imediatamente elenco, contrato, caixa ou folha;
- adiciona as abas **Mercado**, **Observados** e **Negociações**, preservando busca, filtros, perfil do atleta e as opções antigas de venda;
- permite observar e abrir perfis de atletas de outros clubes, iniciar proposta de compra, revisar contrapropostas, cancelar propostas, concluir acordos aceitos e acompanhar histórico;
- permite colocar atletas próprios à venda ou disponíveis para empréstimo; o empréstimo move temporariamente o atleta e seu salário para o clube receptor, preserva o vínculo no clube de origem e devolve o atleta automaticamente no prazo;
- reservas de propostas abertas impedem que a soma de transferências e luvas ultrapasse orçamento ou caixa antes da conclusão; parcelas só movimentam caixa quando liquidadas e ficam registradas no livro-caixa correto para compra e venda;
- contratos de atletas emprestados pelo usuário continuam acessíveis para renovação, enquanto Finanças usa o elenco atual para exibir a folha vigente;
- mantém a página principal de Finanças sem rolagem vertical: os indicadores e atalhos ficam compactos e os históricos, patrocínios e orçamentos abrem em painel de detalhes;
- usa somente `CareerState`, `Club`, `Player`, contratos, `FinanceTransaction` e orçamentos já persistidos; não cria valores, categorias financeiras ou sistemas paralelos;
- não altera Match Engine, resultados, calendário, IDs ou regras de partida.


## Finanças conectadas à carreira — 0.1.1.119

- refaz a tela **Finanças** com abas de Resumo, Receitas, Despesas e Salários, preservando a lista real de lançamentos da carreira como única fonte de dados;
- adiciona saldo mensal reconstituído, filtro de período de 3/6/12 meses, gráfico com meses reais, cards de receita/despesa/resultado e distribuição percentual dos gastos existentes;
- cria previsão do próximo mês apenas pela média de até três meses fechados com lançamentos; enquanto não houver base real, informa que ainda não há histórico suficiente;
- conecta atalhos e categorias aos módulos existentes de Estádio, Mercado, Contratos e Orçamentos, sem duplicar valores em outro sistema;
- mantém Patrocínios, orçamento departamental e histórico completo acessíveis na tela;
- corrige novos lançamentos de compra, venda, renovação e bônus de assinatura para gravarem a data da carreira, não a data física do aparelho;
- não cria custos fictícios de categoria de base, comissão técnica, dívida ou impostos enquanto esses sistemas não existirem no domínio;
- não altera Match Engine, resultados, saves, schema, IDs, estádio ou regras de mercado.


## Pré-jogo alinhado à referência — 0.1.1.118

- refaz a tela **Pré-jogo** seguindo a referência aprovada, com card principal da partida, confronto tático, escalação provável, desfalques, três atalhos e ações Jogar/Simular;
- remove do Pré-jogo a duração da transmissão e o seletor permanente de uniformes; a duração continua configurável nas Configurações e os uniformes passam a abrir em pop-up centralizado;
- não adiciona técnico, clima ou árbitro, porque esses dados não existem no domínio atual;
- calcula a forma recente de cada clube usando os últimos cinco jogos disputados já registrados na carreira;
- usa `LiveRoundSimulator.formationFor/tacticFor`, `LineupEngine.autoSelect` e `MatchStrengthCalculator` para exibir o rival e a comparação de Ataque/Meio-campo/Defesa com a mesma lógica utilizada pela partida;
- mostra os onze titulares selecionados do usuário e a escalação automática real do rival em duas colunas compactas;
- mostra desfalques reais dos dois clubes por lesão, suspensão da competição ou condição física abaixo do limite;
- adiciona **Simular** reutilizando `LiveMatchController.prepareMatch()` + `finishMatch()`, sem criar um segundo Match Engine;
- mantém a escolha automática de contraste de uniformes via `MatchKitResolver` e preserva o fluxo normal de **Jogar Partida**;
- não altera Match Engine, músicas, estádio, saves, schema, IDs ou regras de resultado.


## Correção de consistência do Estádio — 0.1.1.117

- corrige os dois testes que falharam no GitHub Actions da 0.1.1.116; o `flutter analyze` já havia passado sem problemas;
- a visão geral do estádio volta a usar `AppColors.readableAccent` com a cor do clube e `AppColors.foregroundOn` quando o ícone fica sobre o acento, preservando contraste para clubes com cores claras ou escuras;
- a disponibilidade exibida para melhorias agora usa o menor valor entre o orçamento do departamento Estádio e o caixa real do clube;
- o card de melhoria sugerida fica desabilitado quando o custo supera esse valor e informa `Saldo/orçamento insuficiente` em vez de permitir uma ação que seria recusada depois;
- não desfaz manutenção, Centro de Treinamento, obras com prazo/status ou o novo design da 0.1.1.116;
- não altera Match Engine, músicas, regras de partidas, IDs ou resultados.


## Estádio imersivo e três novos sistemas — 0.1.1.116

- refaz a tela Estádio seguindo a referência aprovada, com cabeçalho do clube, visão geral com imagem real do asset, bilheteria, manutenção, centro de treinamento, melhorias e próxima melhoria sugerida;
- adiciona os assets `stadium_night.webp` e `covered_stands.webp`, otimizados para cerca de 483 KiB no total;
- cria condição persistente de Gramado, Estrutura, Segurança e Conforto, com desgaste gradual por avanço de dias e manutenção paga para restauração;
- cria Centro de Treinamento com nível 1–5, qualidade derivada, custo de melhoria e obra com prazo;
- transforma melhorias do estádio em obras persistentes com custo, início, data de conclusão, status em andamento/concluído e aplicação real do nível somente no término;
- mantém as melhorias já existentes de arquibancadas, camarotes, lojas, alimentação, publicidade, estacionamento e museu, agora acessíveis em `Ver todas`;
- usa somente Material Icons já disponíveis no Flutter; não adiciona pacote de ícones;
- não altera Match Engine, regras de partidas, músicas ou IDs existentes.

## Correção do cabeçalho da Home — 0.1.1.115

- corrige o erro do GitHub Actions em `home_dashboard_header.dart`, onde `minHeight` foi passado diretamente ao `Container` apesar de esse parâmetro não existir;
- preserva a altura mínima de 104 px por meio de `BoxConstraints(minHeight: 104)`, mantendo o desenho aprovado da Home;
- a correção é restrita ao cabeçalho da Home e não altera dados, navegação, Match Engine, músicas, saves, IDs, regras ou resultados;
- o log da 0.1.1.114 parou no `flutter analyze`, antes dos testes e do build do APK.

## Home alinhada à referência — 0.1.1.114

- usa novamente a referência visual aprovada da Home como base, em vez da interpretação mais verde da versão anterior;
- restaura a barra superior com menu, nome Tática Manager, notificações e caixa de entrada;
- amplia o cabeçalho do clube e remove o cartão do técnico de dentro desse cabeçalho;
- troca o botão principal neon por um verde escuro próximo da referência, com texto branco e ação no extremo direito;
- aumenta os ícones dos seis atalhos e mantém os cards em azul-grafite, sem fundo verde;
- Próxima Partida ganha escudos maiores, nomes completos e mais espaçamento entre competição, data e estádio;
- Resumo da Temporada mantém os seis indicadores em uma linha e recebe divisores verticais como na referência;
- Classificação e Artilharia voltam a ter largura equilibrada, fundo azul-grafite e rodapés de acesso, sem o gradiente verde que dominava os cards;
- Notícias na Home são compactadas para três linhas para preservar o primeiro enquadramento;
- barra inferior perde o grande indicador verde em formato de cápsula e fica mais discreta;
- corrige `player_avatar_identity_test.dart`, que ainda procurava `PlayerCard` no Elenco depois da tela ter sido redesenhada na 0.1.1.113;
- não altera Match Engine, saves, IDs, regras, resultados, músicas ou assets.

## Elenco em lista compacta — 0.1.1.113

- redesenha somente a tela **Elenco** seguindo a referência fornecida: cabeçalho compacto do clube, lista única e resumo no rodapé;
- remove a faixa de abas `Jogadores / Funções / Status` e não cria substitutos para essas abas;
- mantém a busca e os filtros que já existiam, agora acessíveis pelos ícones do topo;
- cada linha usa dados reais do jogador já existentes no save: número, avatar, nome, posição, GER e moral;
- o cabeçalho usa apenas dados já existentes do clube/carreira: escudo, nome, temporada, reputação, saldo e orçamento de transferências;
- o rodapé calcula total de jogadores, brasileiros e estrangeiros diretamente do elenco;
- o atalho da Home abre o Elenco com retorno visível; a aba principal do GameShell continua sem botão de retorno;
- não altera Match Engine, saves, IDs, regras, resultados, músicas ou assets.

## Correção de Sobre / Novidades — 0.1.1.112

- corrige o único teste que falhou no GitHub Actions da 0.1.1.111: `app_info_test.dart` esperava exatamente três releases recentes;
- limita `AppInfo.recentReleases` às três versões mais recentes (`0.1.1.112`, `0.1.1.111` e `0.1.1.110`), mantendo o histórico antigo nos arquivos de documentação;
- preserva integralmente as cinco músicas otimizadas da 0.1.1.111 e não altera player, Match Engine, saves, IDs, regras ou resultados;
- `flutter analyze` já havia passado sem problemas no log da 0.1.1.111; a correção é restrita ao cadastro de novidades/versionamento.

## Músicas do menu mais leves — 0.1.1.111

- mantém as mesmas cinco músicas da playlist padrão e os mesmos nomes/caminhos dos assets;
- troca internamente a codificação das faixas de Vorbis para **Opus em contêiner OGG**, suportado pelo ExoPlayer/Android;
- preserva estéreo e duração completa, com VBR em torno de 64 kbps para reduzir tamanho sem perda perceptível no uso como música de fundo;
- reduz o conjunto das cinco faixas de **10.386.273 bytes para 8.852.371 bytes**, economia de aproximadamente **14,8%**;
- não altera `AudioCatalog`, fluxo do player, efeitos da partida, Match Engine, saves, IDs ou regras.

## Teste da Home sincronizado — 0.1.1.110

- corrige o único teste que falhou no GitHub Actions da 0.1.1.109: 282 testes passaram e 1 falhou;
- atualiza `calendar_and_standings_ui_test.dart` para validar os componentes usados pela Home atual, em vez de procurar widgets removidos de layouts anteriores;
- mantém a Home visualmente inalterada e preserva atalhos, próxima partida, resumo de seis indicadores, classificação/artilharia e notícias;
- mantém `al-sistemas.json` removido e a playlist padrão reduzida para cinco faixas;
- não altera Match Engine, saves, IDs, regras do jogo ou assets.

## Playlist reduzida e versionamento simplificado — 0.1.1.109

- reduz a playlist padrão do menu de 11 para **5 faixas OGG**, exatamente conforme `musicasmenu.zip`;
- mantém apenas Jim Yosef — Lights, Disfigure — Blank, DEAF KEV — Invincible, Cormak — Flavors e David Bulla — Unexpected;
- remove as outras seis faixas do diretório `assets/audio/menu/` e do `AudioCatalog`;
- remove `al-sistemas.json` e elimina sua dependência no CI, testes e utilitário de versionamento;
- passa `VERSION` a ser a fonte canônica da versão visível e mantém o build do `pubspec.yaml` como `versionCode` Android;
- atualiza README, handoff, prompt de continuação, documentação de áudio e documento desta release;
- não altera Match Engine, saves, IDs ou regras do jogo.

## Correção do analyzer da Home — 0.1.1.108

- remove o parâmetro opcional `icon` de `_DashboardSectionHeader`, que não era fornecido por nenhuma chamada e gerava `unused_element_parameter`;
- mantém intacta a aparência atual dos cards de Classificação e Artilharia;
- corrige o único problema reportado pelo `flutter analyze` no log da 0.1.1.107;
- não altera Match Engine, saves, IDs, regras, imagens ou assets.


## Movimentação visual natural — 0.1.1.107

- substitui o deslocamento linear uniforme por estados visuais individuais de velocidade, aceleração e frenagem;
- adiciona pequenas curvas e atrasos determinísticos para que jogadores não saiam e parem todos juntos;
- vincula o atleta ativo ao ponto inicial do lance já produzido pelo Match Engine;
- corrige o pênalti para reposicionar somente cobrador, goleiro e atletas próximos da área, sem puxar os dois times para uma coluna;
- retorna os setores à formação em tempos diferentes e sincroniza passada, inclinação e sombra à velocidade real;
- estabiliza a âncora dos nomes durante o movimento, reduzindo saltos entre cima, lado e baixo;
- não altera Match Engine, resultado, eventos, coordenadas, saves ou regras e não adiciona imagens.


## Campo legível e uniformes seguros — 0.1.1.106

- adiciona nomes compactos e responsivos junto aos jogadores, com prioridade para o atleta da jogada e posicionamento alternativo para evitar sobreposição;
- permite ao usuário escolher o uniforme principal, reserva ou terceiro antes da partida, mostrando a combinação que será usada;
- mede o contraste entre os uniformes e troca automaticamente o kit adversário quando necessário, com fallback visual seguro se todos forem semelhantes;
- dá aos goleiros uniformes próprios e contrastantes, com mangas, luvas e detalhes específicos;
- refina redes com profundidade, traves, gramado, marcações, bola, sombras e interpolação visual dos movimentos;
- não adiciona imagens e preserva integralmente resultados, eventos, coordenadas e regras do Match Engine.


## Partida visual 2.5D — 0.1.1.105

- mantém o campo retangular e a proporção `105 / 68` restaurados na 0.1.1.104;
- jogadores passam a variar de escala e ordem conforme a profundidade visual, melhorando a leitura de quem está à frente/atrás;
- uniformes reais recebem volume, shorts, meias, padrões do clube, sombras e animação de corrida;
- goleiros ficam visualmente diferenciados sem alterar posição ou lógica;
- bola ganha arco/altura e sombra no gramado em passes, chutes, defesas, trave e gol;
- rede reage ao gol e o campo ganha profundidade discreta de iluminação/borda;
- Match Engine, eventos, saves, IDs e multi-competição permanecem intactos.


## Campo visual restaurado — 0.1.1.104

- mantém a base funcional atual e restaura somente a apresentação do campo usada na 0.1.1.91;
- o painel volta à proporção `105 / 68`, com gramado retangular, marcações, gols, arquibancada Canvas e jogadores do renderer anterior;
- o mapeamento visual volta a ser linear dentro do campo, eliminando a projeção e o campo em imagem introduzidos depois da 0.1.1.91;
- HUD atual, placar, timeline, replay, narração, estatísticas, substituições e eventos continuam nas versões atuais;
- preserva Match Engine, `CareerState` schema 13, saves, IDs e multi-competição.

## Correção do analyzer do campo em imagem — 0.1.1.103

- remove o import redundante `dart:ui` de `test/live_match_visual_experience_test.dart`, único problema apontado pelo `flutter analyze` da 0.1.1.102;
- não altera o campo em imagem, projeção, jogadores, bola, HUD, Match Engine, saves, IDs ou multi-competição.

## Campo real como cenário da partida — 0.1.1.102

- adiciona `assets/images/match/match_field.webp`, otimizado em 1550x625 para casar exatamente com o painel 2.48:1 da partida;
- o Flame passa a desenhar esse cenário completo de estádio/gramado como fundo principal, sem redesenhar grama, linhas, gols ou arquibancada quando o asset está disponível;
- jogadores, bola, destaques, replay e animações continuam sobrepostos pelo renderer existente e continuam recebendo somente os eventos/coordernadas do Match Engine;
- recalibra `projectDisplayPoint` ao trapézio real da imagem para manter atletas e bola dentro das linhas do campo;
- mantém `stadium_crowd.webp` e o campo procedural anterior somente como fallback de segurança;
- preserva `CareerState` schema 13, saves, IDs, multi-competição e Match Engine.


## Workflow do GitHub restaurado — 0.1.1.101

- restaura `.github/workflows/flutter-ci.yml`, que havia desaparecido do ZIP `0.1.1.100` junto com os arquivos ocultos;
- mantém os gatilhos automáticos por `push` e manual por `workflow_dispatch`, permitindo que o GitHub Manager volte a localizar/iniciar a build;
- restaura também `.gitignore` e `android/.gitignore` da última base válida;
- o workflow continua executando análise, testes e build release e publica **somente o APK versionado** como Artifact;
- nenhuma alteração funcional da base `0.1.1.100` foi removida ou refeita.


## Sincronização de versão — 0.1.1.100

- atualiza a release visível para `0.1.1.100` (versionCode `101`, pubspec `0.1.1+101`);
- não há alterações de código nesta entrega, apenas metadados de versão/documentação;
- não altera campo, jogadores, Match Engine, saves, IDs ou multi-competição.

## Jogadores e gramado mais nítidos — 0.1.1.98

- redesenha os jogadores da partida ao vivo como tokens sólidos de alto contraste (corpo em cápsula única com padrão do uniforme, cabeça simples, sombra e brilho sutis) no lugar da figura anatômica fina que virava mancha na escala real da tela;
- deixa o gramado mais verde/saturado, com listras de corte mais contrastantes, linhas do campo mais grossas e perspectiva mais acentuada para o efeito de câmera de transmissão;
- não altera Match Engine, eventos, placar, saves, IDs ou multi-competição.

## Correção dos testes da transmissão — 0.1.1.97

- corrige a regressão estrutural da partida para validar a perspectiva `_perspectiveInset(...)` e a escala atual `0.58` do campo redesenhado;
- mantém `AppInfo.recentReleases` limitado às três releases mais recentes, como a tela Sobre/Novidades e o teste já esperam;
- não altera o campo, a torcida, Match Engine, saves, IDs ou multi-competição.

## Correção do renderer da bola — 0.1.1.96

- corrige o único erro do `flutter analyze` da 0.1.1.95 no campo redesenhado;
- troca a chamada inexistente `drawMatchBall` pela API real `drawMatchBallGraphic` de `match_ball_styles.dart`;
- elimina também o warning de import não utilizado sem alterar o desenho do campo ou a lógica da partida;
- preserva Match Engine, `CareerState` schema 13, saves, IDs e multi-competição.

## Campo da partida redesenhado — 0.1.1.95

- redesenha o gramado da partida praticamente do zero, com perspectiva mais equilibrada e enquadramento mais próximo do mockup aprovado;
- refaz a moldura do estádio, o entorno do campo, as luzes, a sensação de profundidade, as marcações e os gols;
- reordena os jogadores por profundidade para evitar sobreposição visual ruim e reduz novamente a escala deles dentro do gramado;
- preserva a torcida existente ao fundo, sem tocar em Match Engine, timeline, placar, saves, IDs ou multi-competição.

## Transmissão ao vivo refinada — 0.1.1.94

- suaviza a perspectiva do campo para ficar mais próxima do mockup de transmissão, mantendo o estádio/torcida existente ao fundo;
- reduz o tamanho visual dos jogadores para melhorar leitura das linhas, espaçamento e proporção dentro do gramado;
- amplia placar, faixa da rodada, timeline e controles sem alterar a lógica da partida;
- redesenha posse, chutes, chutes no gol e cartões com indicadores gráficos e contagens derivadas apenas dos eventos já apresentados;
- preserva Match Engine, timeline, `CareerState` schema 13, saves, IDs e multi-competição.

## Torcida integrada à partida — 0.1.1.93

- integra `assets/images/match/stadium_crowd.webp` como fundo da arquibancada da partida, por trás do campo e dos jogadores;
- mantém o estádio desenhado em Canvas como fallback caso o asset não possa ser carregado;
- o asset foi otimizado para WebP (~136 KB), evitando impacto relevante no APK;
- a imagem é somente apresentação: Match Engine, timeline, placar, cartões, substituições e resultado continuam inalterados;
- corrige o único `undefined_identifier` do GitHub Actions da 0.1.1.92 no teste `live_match_visual_experience_test.dart`.

## Partida ao vivo em perspectiva — 0.1.1.92

- reformula apenas a apresentação da partida: o Match Engine continua sendo a única fonte de eventos, placar, cartões e resultado;
- campo Flame passa a usar projeção trapezoidal/perspectivada, gols com profundidade, arquibancadas, público e iluminação desenhados em Canvas, sem novo asset de imagem;
- jogadores de campo ficam maiores e passam a usar `ClubKit` real do mandante/visitante, incluindo padrões de listras, faixa, metades e degradê; goleiros recebem contraste visual próprio somente no renderer;
- placar, faixa da rodada, timeline já apresentada e controles aproximam a tela da referência de transmissão sem antecipar eventos futuros;
- Passagem do Tempo ganha datas Hoje/Amanhã e informa processos que já existem no avanço diário: condição/fadiga, contratos/mercado e calendário/notícias;
- preserva `CareerState` schema 13, saves, IDs, multi-competição, CPU e Match Engine.

## Tipografia responsiva da Home e correção de analyzer — 0.1.1.91

- aumenta em 3 px/lp a base das fontes da Home, usando encaixe responsivo em áreas estreitas e sem alterar as dimensões dos cards;
- tabela compacta passa a exibir o nome completo dos clubes;
- botão central usa `AVANÇAR DIA` e `JOGAR PARTIDA`, competição aparece como `Brasileiro Série A` e escudos da Próxima Partida crescem 10 px;
- Últimas Partidas passa a indicar também a rodada com o rótulo `RODADA`;
- corrige os quatro problemas apontados pelo `flutter analyze` da 0.1.1.90 no novo pré-jogo: import da extension `PlayerPositionX`, parâmetro opcional não utilizado e aspas do teste estrutural;
- preserva `CareerState` schema 13, saves, IDs, multi-competição, CPU, mercado, contratos e Match Engine.

## Preparação da partida premium — 0.1.1.90

- remodela o pré-jogo usando apenas os dados e funções já existentes da carreira;
- destaca o confronto com escudos, VS, competição, data, horário, estádio, mando e status do dia de jogo;
- mantém o seletor real de duração de 1/2/3 min por tempo em apresentação mais integrada;
- reorganiza Plano de jogo com formação, titulares, força, Escalação, Tática e autoescalação;
- substitui a grade de titulares por um campo tático somente leitura alimentado por `LineupValidation.assignments`;
- reutiliza `assets/images/home/match_stadium.webp` já presente no projeto; nenhuma imagem nova foi criada;
- preserva Match Engine, Flame, saves, IDs, calendário e fundação multi-competição.

## Ajustes finos da Home — 0.1.1.89

- aumenta fontes de finanças, próximo jogo, estádio, atalhos, notícias, classificação e artilheiros sem recuperar alturas excessivas;
- aumenta os escudos e a área visual da Próxima Partida, além de dar mais presença à faixa Dia de jogo/Preparação;
- remove os rodapés redundantes Ver tabela e Ver ranking e mantém os próprios cards como acesso às telas completas;
- mostra até quatro notícias recentes e aproveita o espaço inferior com uma faixa compacta de últimas partidas baseada em `matchHistory` quando a altura da tela comporta;
- pontos de atenção nos atalhos aparecem somente para estados reais já existentes: escalação inválida, dia de jogo, proposta financeira pendente e jogador lesionado;
- preserva `CareerState` schema 13, saves, IDs persistentes, fundação multi-competição e Match Engine.

## Correção do CI — 0.1.1.87

- o GitHub Actions da 0.1.1.86 confirmou `flutter analyze` sem problemas e executou 271 testes; 270 passaram;
- a única falha era estrutural: o teste da Home ainda procurava `PREPARAÇÃO EM ANDAMENTO`, enquanto o card compacto atual usa `PREPARAÇÃO • ...`;
- atualiza somente a expectativa do teste, sem alterar a Home, partida, saves, IDs, multi-competição ou Match Engine.

## Correção do CI — 0.1.1.86

- corrige o único `undefined_identifier` apontado pelo `flutter analyze` da 0.1.1.85 em `live_substitution_pause_test.dart`;
- a expectativa que procura `Confirmar ${plannedChanges.length} trocas` passa a usar string raw, evitando interpolação dentro do próprio teste;
- não altera o fluxo de substituições, a Home compacta, saves, IDs, fundação multi-competição ou Match Engine.

## Home compacta — 0.1.1.85

- reduz significativamente altura do cabeçalho, finanças, próxima partida, preparação, confiança, panorama e atalhos;
- move o comando Avançar para o cabeçalho da Próxima Partida, eliminando a faixa verde isolada que ocupava uma linha inteira;
- Confiança da Diretoria passa a exibir porcentagem primeiro e estádio depois, sem foto do estádio;
- Notícias, classificação e artilheiros passam a compartilhar a mesma linha em larguras de telefone compatíveis, com fallback responsivo para telas mais estreitas;
- o quadro do escudo no cabeçalho usa as cores reais disponíveis do clube em vez de forçar borda verde;
- reduz padding inferior da Home porque a navegação do `GameShell` já fica fora da área útil do conteúdo;
- preserva `CareerState` schema 13, saves, IDs, multi-competição, CPU, mercado, contratos e Match Engine.

## Política obrigatória de release

Toda correção, alteração, refatoração ou entrega deve atualizar a versão antes de ser publicada. O padrão visível é `A.B.C.D`; para esta linha, a próxima entrega normalmente será `0.1.1.148`, salvo quando houver um incremento funcional maior.

Antes de publicar:

```bash
python3 tool/versioning.py sync
python3 tool/versioning.py verify
```

O workflow Gerar APK valida cada arquitetura, versão e assinatura. Publica quatro APKs em Artifacts independentes e, na main assinada, os quatro APKs e `update.json` no GitHub Releases. Consulte `docs/DISTRIBUICAO_ANDROID.md`.


## Fluxo de substituições em lote — 0.1.1.84

- a janela de substituições não fecha mais ao preparar a primeira troca;
- permite adicionar várias trocas, revisar a lista e remover uma preparação antes de confirmar;
- apenas `Confirmar trocas` altera a partida, e cancelar a janela descarta todo o lote;
- o `LiveMatchController` valida o lote inteiro antes de aplicar, evitando estado parcial;
- várias trocas confirmadas juntas usam uma única janela, respeitando cinco substituições, três janelas e a exceção do intervalo;
- preserva Match Engine, Flame apenas visual, `CareerState` schema 13, saves, IDs e fundação multi-competição.

## Regra de substituições — 0.1.1.83

- mantém o limite de cinco jogadores substituídos por partida e adiciona o limite de três janelas durante o tempo regulamentar;
- várias trocas feitas no mesmo minuto contam como uma única janela;
- substituições feitas no intervalo continuam contando no total de cinco, mas não gastam uma janela;
- a regra passa a ser centralizada em `LiveSubstitutionRules` e usada pelo `LiveMatchController` e pela tela, evitando depender apenas de bloqueio visual;
- o sheet mostra jogadores usados e janelas consumidas;
- testes funcionais cobrem quinta/sexta troca, repetição no mesmo minuto, quarta janela e exceção do intervalo;
- não altera `CareerState` schema 13, saves, IDs, calendário multi-competição ou o Match Engine de simulação.

## Correção de teste — 0.1.1.82

- corrige a única falha restante do GitHub Actions da 0.1.1.81, depois de 266 testes aprovados;
- a expectativa de `Departamento\nMédico` passa a usar string raw no teste estrutural, preservando literalmente o escape presente no código Flutter;
- não altera a Home, os fundos WebP, dados, saves, IDs, fundação multi-competição ou Match Engine.

## Correção da Home — 0.1.1.81

- corrige o erro de sintaxe identificado pelo GitHub Actions na 0.1.1.80: `_HomeBackdrop` não era fechado antes de `_DayAdvanceTransition`;
- elimina os 33 erros em cascata do analyzer causados pelo aninhamento acidental das classes seguintes;
- adiciona uma regressão estrutural específica para esse fechamento;
- não altera layout, assets, dados, saves, IDs, fundação multi-competição ou Match Engine.

## Revisão integrada da Home — 0.1.1.80

- evolui a Home da 0.1.1.79 sem criar dados novos: o bloco inferior agora fica enquadrado em um painel único, com backdrop mais vivo e linguagem visual mais coesa;
- os atalhos passam a usar cards fixos, coloridos e mais compactos, reduzindo sensação de blocos soltos;
- Notícias & Destaques deixa o carrossel e vira uma lista compacta, trazendo mais informação para o primeiro enquadramento;
- Confiança da Diretoria e Panorama da Temporada ficam mais próximos, enquanto tabela e artilharia ganham rodapés de navegação mais claros;
- preserva `CareerState` schema 13, saves, fundação multi-competição, CPU, finanças e Match Engine.

## Revisão visual da Home — 0.1.1.79

- aproxima a Home da referência visual aprovada sem inventar informações: clube, temporada, finanças, próximo jogo, estádio, classificação e confiança continuam vindo do save;
- adiciona dois fundos originais otimizados para os cards de Próxima Partida e Estádio;
- reorganiza cabeçalho, finanças, partida, confiança, panorama e avanço, mantendo notícias, atalhos e rankings existentes abaixo do primeiro bloco da Home;
- corrige o chevron sem ação do Panorama da Temporada, que agora abre a classificação já existente;
- preserva `CareerState` schema 13, saves, IDs persistentes, fundação multi-competição, CPU, mercado, contratos e Match Engine.

## Correção de CI — 0.1.1.78

O GitHub Actions da 0.1.1.77 passou pelo `flutter analyze` sem problemas e executou 266 testes: 262 passaram e quatro falharam. Três falhas tinham a mesma causa: `seasonComplete` confiava no flag persistido `CompetitionSeasonState.completed`, que podia ficar desatualizado em fluxos legados que já haviam marcado todos os fixtures como disputados. A conclusão da temporada agora deriva dos fixtures de cada competição carregada e usa o flag apenas como fallback quando não existe calendário. O quarto teste era estrutural e ainda procurava a lógica de fadiga dentro do `LiveMatchController`; ele foi atualizado para validar a delegação ao `MatchCareerImpactEngine`, onde a regra continua implementada.

## Correção de CI — 0.1.1.77

O GitHub Actions da 0.1.1.76 avançou até `flutter analyze` e revelou dois erros da mesma causa em `competition_state_engine.dart`: a lista vazia usada para competições sem tabela foi inferida como `List<dynamic>`. A correção tipa explicitamente o resultado como `List<Standing>` e adiciona teste de regressão para esse caminho, sem alterar schema 13, calendários, saves, IDs ou Match Engine.

## Fundação multi-competição — 0.1.1.76

A carreira agora persiste `CompetitionSeasonState` por competição: tabela, progresso, estatísticas e disciplina não dependem mais de um único estado global. Os fixtures continuam num calendário global, com metadados de fase/grupo/confronto, permitindo que o mesmo clube participe de torneios simultâneos. O Match Engine continua único e desacoplado do save; `MatchCareerImpactEngine` aplica seus resultados à competição correta. Competições internacionais futuras possuem espaço próprio no catálogo, sem serem associadas artificialmente a um país. Detalhes em `docs/MULTI_COMPETITION_FOUNDATION.md` e `docs/RELEASE_0.1.1.76.md`.

## Etapa atual

A `0.1.1.75` introduz a configuração de ligas por save sem adicionar competições fictícias. A criação passa a oferecer Rápido, Equilibrado, Mundo amplo e Personalizado; a liga do clube escolhido permanece completa e o `CareerState` schema 12 persiste o nível de cada competição. Ligas completas continuam no Match Engine atual, enquanto partidas CPU de futuras ligas em segundo plano podem usar uma resolução estatística agregada sem Flame. O SQLite v3 passa a manter resumo leve dos cards da Central de Carreiras, de modo que `listSaves()` não precise selecionar/desserializar o payload completo. A criação reutiliza o pacote de clubes já carregado e a temporada deriva seu total real de rodadas. Saves e IDs existentes são preservados.

A `0.1.1.74` substitui integralmente a música de menu anterior pelas 11 faixas OGG fornecidas para o projeto, removendo `football.mp3` e os cinco loops M4A antigos. O mesmo `AudioManager` passa a expor faixa atual, seleção manual e próxima música, enquanto a playlist personalizada do aparelho continua compatível. A tela de Áudio ganha um componente separado para a playlist navegável. A apresentação exibida somente na primeira entrada da carreira também é reorganizada para aproximar o botão da matéria, eliminar o grande vazio vertical e integrar melhor o conteúdo ao azul-grafite, sem alterar a flag do onboarding, saves, `CareerState` schema 11, SQLite v2, IDs ou Match Engine.

A `0.1.1.73` corrige o único teste restante do GitHub Actions da 0.1.1.72. O código funcional já estava correto: a confirmação de salvamento havia sido modularizada para `club_editor_import_actions.dart` e `editor_feedback_dialog.dart`, enquanto `editor_experience_test.dart` ainda procurava `_showSaveConfirmation` e o `AlertDialog` antigo somente em `club_editor_screen.dart`. O teste agora valida a composição atual (`_save` + `showEditorNotice` + `AlertDialog` central) sem reintroduzir código obsoleto. UI, `CareerState` schema 11, SQLite v2, IDs, saves e Match Engine permanecem inalterados.

A `0.1.1.72` corrige os nove warnings `invalid_use_of_protected_member` encontrados pelo GitHub Actions na 0.1.1.71. A causa era a refatoração das ações do editor para uma `extension`, que passou a chamar o método protegido `State.setState` fora de um membro da própria subclasse de `State`. As ações continuam modularizadas em `club_editor_import_actions.dart`, mas agora solicitam a atualização por `_updateEditorState`, definido dentro de `_ClubEditorScreenState`. Não há mudança visual nem de comportamento do editor, `CareerState` permanece no schema 11, SQLite v2, IDs/saves e Match Engine não mudam.

A `0.1.1.71` aprimora a Central de Carreiras e a edição sem alterar o Match Engine: os saves ficam em cards acionáveis com escudo, colocação, próximo jogo e lixeira direta; a tela inicial passa a usar logo arredondada, “Carregar jogo salvo” e um rodapé Beta 2.0 que abre a Central de Diagnóstico. Técnicos sem aparência personalizada passam a receber faces estáveis e distintas por perfil. A Central de Edição é apresentada como “Editar dados do jogo”, mantém clubes em tela própria, ganha tutorial interno, ações de importação/restauração compactas, confirmações personalizadas e mensagens centrais. A edição de técnicos coloca Exportar dados e Padrão lado a lado, e a bola da partida passa a ser escolhida visualmente usando o mesmo catálogo gráfico aplicado pelo renderer. O diagnóstico passa a exibir contexto/stack e registrar também falhas operacionais de carreira/editor. `CareerState` permanece no schema 11, SQLite v2, IDs e saves existentes são preservados.

A `0.1.1.70` corrige os dois testes que interromperam o GitHub Actions depois que os 238 testes anteriores passaram. A falha não estava no código funcional: o editor de aparência foi reorganizado em `TRAÇOS DO ROSTO`, mas o teste ainda procurava os antigos cards separados `OLHOS`/`SOBRANCELHAS`; e o atalho padrão da Central de Edição foi movido para `career_hub_info_links.dart`, enquanto o teste continuava lendo apenas `career_hub_screen.dart`. Os testes agora acompanham a composição atual e continuam protegendo olhos, sobrancelhas, recorte de foto, editor padrão e editor por save. UI, gameplay, `CareerState` schema 11, saves, IDs e Match Engine não mudam.

A `0.1.1.69` reformula o fluxo de criação da carreira e clareia a identidade do Tática Manager com base azul-grafite, cards em camadas e verde reservado aos destaques. Formação e clubes ficam mais compactos, a seleção de técnicos perde pesquisa/filtros, a aparência é agrupada em componentes menores, a assinatura deixa o papel branco provisório e uma apresentação de chegada usa técnico, clube, escudo, competição, temporada e data reais somente na primeira entrada da nova carreira. A primeira abertura do aplicativo passa a exigir aceite de Termos de Uso com Política de Privacidade interna, e a Central de Carreiras ganha links discretos para Sobre, Como funciona, Termos, Privacidade, Edição e Configurações. A duração visual passa a 1, 2 ou 3 minutos por tempo e pode ser escolhida já na criação da carreira; saves antigos 4/6/8 são convertidos para os presets equivalentes sem subir o `CareerState` schema 11 e sem alterar o Match Engine.

A `0.1.1.68` corrige o único lint restante revelado pelo `flutter analyze` no GitHub Actions da 0.1.1.67: o `DashboardSectionHeader` passa a usar elemento null-aware para o `trailing`. A revisão da etapa seguinte do CI também encontrou uma inconsistência já presente em Sobre / Novidades, que tinha quatro releases apesar do teste exigir três; a lista volta ao limite histórico sem alterar visual, gameplay, `CareerState` schema 11, saves, IDs ou Match Engine.

A `0.1.1.67` corrige os erros reais apontados pelo `flutter analyze` no GitHub Actions da 0.1.1.66: remove o encadeamento `.where` duplicado que deixou o cálculo de substituições sintaticamente inválido, adiciona os imports das extensões que fornecem `label` para pressão e formação no Dia de Jogo e elimina dois avisos de código não utilizado em Finanças. Não há mudança visual, de schema, save, IDs ou regras do Match Engine.

A `0.1.1.66` faz a auditoria de consistência da reformulação visual: áreas que exibiam seta, destaque ou aparência de ação passam a abrir módulos já existentes; Finanças conecta categorias a Estádio, Contratos e Mercado; cards da Base e o resumo de Contratos respondem ao toque; cores de clubes muito escuras ganham contraste seguro; Patrocínios evita fundos de cards aninhados; e o Estádio só habilita obras quando orçamento reservado e caixa do clube permitem. A arquitetura, o `CareerState` schema 11, saves, IDs e o Match Engine permanecem inalterados.

A `0.1.1.65` reformula visualmente Contratos, Categoria de Base, Departamento Médico, Estádio, Dia de Jogo e Finanças sem adicionar sistemas fictícios: os painéis usam contratos, base, condição/fadiga/lesões, infraestrutura/receitas do estádio, preparação real da partida e transações financeiras já persistidas. O Estádio recebe uma cena noturna animada via `CustomPaint`, enquanto os novos layouts ficam separados em componentes menores. A partida ao vivo passa a impor no `LiveMatchController` o limite de cinco substituições e impede o retorno de atleta já substituído; a UI apenas expõe a contagem. `CareerState` permanece no schema 11 e saves/IDs não mudam.

A `0.1.1.62` adiciona packs separados de escudos no formato `tatica-manager-logos` v1. A Central de Edição pode importar de 1 a 20 logos por arquivo `.tmlogos`/JSON, sempre vinculados ao ID permanente do clube, com validação das imagens e prévia antes de aplicar. O recurso altera somente `iconBase64`, preservando nomes, jogadores, técnicos, estádio, uniformes, saves, schema 11 e Match Engine.

A `0.1.1.61` alinha os três testes estruturais que falharam depois que o analyzer da 0.1.1.60 passou: a criação do técnico agora é validada pelo rótulo atual `País`, Finanças pelas seções remodeladas `Salários` e `Patrocínios`, e os avatares da Home pelos widgets modulares `home_dashboard_news.dart`/`home_dashboard_rankings.dart`. Não há alteração de código funcional, saves, schema 11, Match Engine ou workflow.

A `0.1.1.60` corrige os dois warnings `unused_element_parameter` apontados pelo GitHub Actions na Home 0.1.1.59. Os cards de Notícias e Rankings deixam de declarar um `padding` opcional que nunca recebia valor diferente do padrão; o layout visual permanece igual e não há alteração em saves, schema 11, Match Engine ou workflow.

A `0.1.1.59` remodela a Home no padrão visual premium da referência, usando dados reais de clube, técnico, próximo jogo, classificação, notícias e artilheiros sem alterar saves ou Match Engine.

A `0.1.1.58` remove o import redundante de `dart:ui` em `diagnostic_service.dart` apontado pelo `flutter analyze` no GitHub Actions. A correção não altera o comportamento da Central de Diagnóstico, áudio, saves, Match Engine ou workflow.

A `0.1.1.57` corrige o bloqueio real do GitHub Actions da 0.1.1.56 em `audio_file_store.dart`: a importação múltipla continua sequencial e em streaming, mas deixa de usar `Stream.pipe(IOSink)`, incompatível com a tipagem `Uint8List` do Flutter 3.47.1, e passa a gravar cada chunk no mesmo `IOSink`. A release também migra documentação e metadados para o repositório oficial `https://github.com/adriedsonlemoz/Tatica-Manager`, sem alterar saves, schema 11, Match Engine ou workflow.

A `0.1.1.53` alinha os dois testes restantes da Caixa de Entrada às três propostas comerciais criadas junto da carreira. Idempotência e tombstone continuam sendo validados pela mensagem-alvo, sem alterar código funcional, Match Engine, administração, schema ou saves da 0.1.1.52.

A `0.1.1.49` integra o novo áudio de menu/interface, corrige defaults de narração e velocidade, centraliza feedback tátil e avisos, adiciona bola visual personalizável, foto própria do técnico com editor compacto, navegação hierárquica de Clubes e acabamento em Contratos/Classificação, preservando o schema 9 e o Match Engine.

A `0.1.1.48` corrige os dois testes estruturais restantes revelados pelo GitHub Actions da 0.1.1.47. Os testes agora acompanham a modularização real da Central de Mercado e validam `PlayerAvatar` em `market_components.dart`, além da abertura de `showIncomingTransferOfferDialog` pela Home e pela aba de propostas recebidas. Não há alteração funcional, de save, IDs, schema ou Match Engine.

A `0.1.1.47` é uma release corretiva do CI da 0.1.1.46: corrige as strings monetárias `R$` dos filtros do Mercado, o import explícito de `ManagerCareerHistoryEntry` no engine da carreira do técnico e a tipagem inteira da receita de hospitalidade do Estádio. Não altera schema 9, saves, IDs, regras do mercado, finanças ou Match Engine.

A `0.1.1.46` transforma o Mercado em uma Central de Mercado com busca/filtros avançados, scouting progressivo, negociações persistentes, contrapropostas e parcelamento financeiro real; adiciona Categoria de Base, Departamento Médico e Caixa de Entrada persistentes e conectados ao avanço diário. Home, classificação, clubes, calendário e estatísticas passam a compartilhar navegação por jogador/clube/partida, o ranking de técnicos evolui com a carreira e escudos personalizados usam fundo neutro/transparência e `BoxFit.contain`. O `CareerState` sobe ao schema 9 com novos campos opcionais e leitura retrocompatível do schema 8.

A `0.1.1.45` evolui o ciclo do dia de jogo e a carreira profissional do treinador: o pré-jogo mostra titulares antes dos indisponíveis e pode aplicar a melhor escalação, a Home recebe transição diária e apresentação especial ao chegar a uma partida, o calendário deixa de concentrar rodadas aos domingos, a Escalação ganha campo mais alto/banco por setores/inelegíveis separados e as substituições mantêm o relógio pausado até a alteração ser aplicada pelo `LiveMatchController` ao Match Engine. O treinador agora possui trajetória persistida, pode deixar o clube, procurar vagas e receber propostas de acordo com reputação/desempenho.

A `0.1.1.44` evolui áudio, Classificação e Finanças, adiciona a primeira versão do módulo de Estádio e uma base persistível de patrocinadores. A Classificação mostra movimento entre rodadas e o nome completo da competição; Finanças passa a separar receitas/despesas por área, exibe maiores salários clicáveis e receitas comerciais do estádio. O Match Engine agora transforma o segundo amarelo em vermelho, remove o atleta das assignments ativas e impede participação posterior; Flame apenas representa visualmente a expulsão. Os principais efeitos e a navegação usam os sons enviados, e a música inicia desligada por padrão.

A `0.1.1.43` corrige o único teste restante revelado pelo GitHub Actions da 0.1.1.42: o teste de identidade visual passa a reconhecer o novo `PlayerCard` do Elenco e valida que ele contém `PlayerAvatar`, em vez de procurar os parâmetros antigos `showAvatar`/`showCondition` do `PlayerRow`. Nenhuma lógica ou UI foi alterada.

A `0.1.1.42` corrige o único bloqueio do `flutter analyze` da 0.1.1.41: adiciona o import da extensão `PlayerPositionX` no campo da Escalação para resolver `PlayerPosition.label`, sem alterar lógica, saves, IDs ou Match Engine.

A `0.1.1.41` reformula Elenco/Escalação com cards e status compartilhados, campo horizontal com avatar e OVR efetivo, Autoescalação/trocas por função, foto personalizada no editor, forma recente, mute rápido e tática ao vivo compacta. A penalidade por posição continua centralizada no `LineupEngine` e consumida pelo Match Engine.

A fundação já possui múltiplas carreiras, controladores separados e Match Engine modular. A `0.1.1.6` introduziu calendário diário, preparação pré-jogo, indisponibilidade de atletas e etapas completas da partida. A `0.1.1.7` oficializou o novo ícone e estabilizou o build em JVM 17. A `0.1.1.8` corrige vendas/negociações e adiciona histórico de temporadas. A `0.1.1.9` amplia calendário, notícias, recuperação, mercado/contratos e apresentação dos eventos da partida, além de publicar somente o APK nos Artifacts. A `0.1.1.10` corrige o CI removendo um import não utilizado que bloqueava `flutter analyze`. A `0.1.1.11` torna os testes de versionamento dinâmicos para evitar falhas a cada nova release. A `0.1.1.12` centraliza o ciclo de vida dos contratos, libera jogadores vencidos sem duplicação e reconcilia saves antigos ao abrir a carreira. A `0.1.1.13` substitui os clubes padrão por identidades fictícias com IDs neutros. A `0.1.1.14` amplia essa base para um editor completo de clube, estádio, uniformes, ícone, elencos, jogadores e livres, com pacote comunitário v2 e proteção dos IDs persistentes. A `0.1.1.15` reorganiza a criação de carreira com caminho Países > Brasil > Liga > Série A > Clubes, grade em duas colunas, overall/estrelas/orçamento, amplia o perfil e histórico do técnico e reforça a validação de escudos personalizados. A `0.1.1.16` corrige os cinco lints apontados pelo GitHub Actions da 0.1.1.14 e reforça a disciplina de versionamento/CI antes de novas entregas. A `0.1.1.17` reorganiza editor e criação de carreira, adiciona seletor visual de cores, importação XML com tratamento de encoding, origem estruturada do técnico e fluxo de criação em quatro etapas. A `0.1.1.18` corrige os seis erros de análise estática encontrados pelo GitHub Actions da 0.1.1.17 nos testes do editor, sem alterar a lógica do jogo. A `0.1.1.19` remove o import redundante de `dart:typed_data` detectado pelo `flutter analyze` da 0.1.1.18, sem alterar a lógica do jogo. A `0.1.1.20` alinha a mensagem visual do seletor de escudo ao limite de 32–1024 px, corrigindo o único teste restante do CI da 0.1.1.19. A `0.1.1.21` inicia o mercado CPU orientado por carências de elenco, com recrutamento direcionado, proteção do clube do usuário e limite de negócios por rodada. A `0.1.1.22` adiciona notícias de mercado, venda estratégica, concorrência controlada por jogadores e proteção financeira por operação. A `0.1.1.23` torna propostas da CPU por atletas do usuário realmente negociáveis, com aceite, recusa, contraproposta, expiração e preparação estrutural do mercado para futuras ligas. A `0.1.1.24` fecha a primeira fase do mercado com prioridade estável por janela e alvos alternativos, amplia a classificação compacta da Home, melhora o avanço diário e deixa a criação de carreira mais compacta e visual. A `0.1.1.25` corrige três lints `unnecessary_non_null_assertion` encontrados pelo GitHub Actions da 0.1.1.24 nos testes do mercado, sem alterar a lógica do jogo. A `0.1.1.26` corrige a promoção de nulabilidade desses mesmos testes após o analyzer da 0.1.1.25 apontar `unchecked_use_of_nullable_value`, novamente sem alterar a lógica funcional. A `0.1.1.27` corrige os oito testes revelados depois que o analyzer passou: usa compradores de força compatível nos fixtures de proposta, mantém o teto salarial real da CPU e dá prioridade ao título de contratação de destaque para atletas de overall elevado. A `0.1.1.28` inicia a evolução gráfica dos jogadores com avatares 2D determinísticos por ID, integra rostos ao Elenco, Perfil, Mercado, negociações e notícias e preserva schema, IDs e lógica do jogo. A `0.1.1.29` moderniza a partida ao vivo com placar compacto sempre visível, narração contínua, notificações de eventos, substituições com avatares, ajustes táticos completos e representação Flame das trajetórias já calculadas pelo Match Engine. A `0.1.1.30` transforma o campo 2D em orientação horizontal 105:68, mantendo o aplicativo em retrato e rotacionando somente a representação das coordenadas da timeline para preparar passes, chutes e movimentação lateral sem alterar o Match Engine. A `0.1.1.31` evolui a criação de carreira e o ciclo da partida com bandeiras reais, aparência persistente do treinador, formações compactas e animadas, preparação pré-jogo mais organizada, pós-jogo em duas etapas com avatares nos eventos, ajustes ao vivo mais visuais e mensagens de avanço diário integradas ao layout. A `0.1.1.32` inicia a camada de transmissão da partida com replay de gols derivado da timeline, câmera/zoom discreto, jogadores reagindo aos lances, overlays animados para eventos e cronômetro mais vivo, mantendo Flame somente como representação visual. A `0.1.1.33` aprofunda a partida 2D com mergulhos do goleiro, comemorações em grupo, pênaltis apresentados como momento especial, bola na trave gerada pelo Match Engine, replay de trave/pênalti defendido, transições de intervalo/fim e estádio/torcida mais vivos. A `0.1.1.35` corrige os cinco bloqueios do `flutter analyze` revelados pelo GitHub Actions da 0.1.1.33, preservando integralmente a partida 2D avançada. A `0.1.1.36` adiciona a primeira camada completa de áudio: cinco músicas originais de menu em reprodução aleatória, efeitos de interface e partida, volumes independentes, importação de playlist/sons do aparelho e integração reativa aos `MatchEvent` sem mover regras para Flame. A `0.1.1.37` acrescenta narração falada opcional por TTS do aparelho, com liga/desliga e volume próprios, sem narrar posse/passes e sem adicionar locuções gravadas ao APK.

Para continuar o projeto em outra IA, comece por `AI_HANDOFF.md` e `docs/PROMPT_CONTINUACAO_IA.md`.

Consulte também `docs/RELEASE_0.1.1.37.md`, `docs/RELEASE_0.1.1.36.md`, `docs/AUDIO_SYSTEM.md`, `docs/RELEASE_0.1.1.35.md`, `docs/RELEASE_0.1.1.34.md`, `docs/RELEASE_0.1.1.33.md`, `docs/RELEASE_0.1.1.32.md`, `docs/RELEASE_0.1.1.31.md`, `docs/RELEASE_0.1.1.30.md`, `docs/RELEASE_0.1.1.29.md`, `docs/RELEASE_0.1.1.28.md`, `docs/RELEASE_0.1.1.27.md`, `docs/RELEASE_0.1.1.26.md`, `docs/RELEASE_0.1.1.25.md`, `docs/RELEASE_0.1.1.24.md`, `docs/RELEASE_0.1.1.23.md`, `docs/RELEASE_0.1.1.22.md`, `docs/RELEASE_0.1.1.21.md`, `docs/CPU_MARKET.md`, `docs/RELEASE_0.1.1.20.md`, `docs/RELEASE_0.1.1.19.md`, `docs/RELEASE_0.1.1.18.md`, `docs/RELEASE_0.1.1.17.md`, `docs/RELEASE_0.1.1.16.md`, `docs/RELEASE_0.1.1.15.md`, `docs/RELEASE_0.1.1.14.md`, `docs/RELEASE_0.1.1.13.md`, `docs/CLUB_IDENTITIES.md`, `docs/RELEASE_0.1.1.12.md`, `docs/RELEASE_0.1.1.11.md`, `docs/RELEASE_0.1.1.10.md`, `docs/RELEASE_0.1.1.9.md`, `docs/RELEASE_0.1.1.8.md`, `docs/RELEASE_0.1.1.7.md`, `docs/RELEASE_0.1.1.6.md`, `docs/RELEASE_0.1.1.5.md`, `docs/RELEASE_0.1.1.4.md`, `docs/RELEASE_0.1.1.3.md`, `docs/ETAPA_1.md`, `docs/CARREIRAS_E_ESTADO.md`, `docs/REFATORACAO_CONTROLLERS.md` e `docs/REFATORACAO_MATCH_ENGINE.md`.


### Narração falada opcional

A release 0.1.1.37 usa TTS do próprio aparelho para narrar lances importantes. O recurso pode ser ligado/desligado e possui volume próprio em Configurações → Áudio. Posse e passes não são falados, e o Match Engine continua independente da camada de áudio.
