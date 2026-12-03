# Mercado controlado pela CPU

A partir da 0.1.1.21, os clubes controlados pela CPU avaliam o próprio elenco antes de contratar. A 0.1.1.22 aprofunda essa base com venda estratégica, concorrência por jogadores, proteção financeira e notícias de mercado. A 0.1.1.24 fecha a primeira fase com planejamento estratégico estável por janela e lista curta de alternativas.

## Responsabilidades

- `CpuSquadNeedsEngine`: mede profundidade e qualidade por posição e informa prioridades de contratação.
- `CpuRecruitmentEngine`: escolhe agentes livres ou alvos em outros clubes considerando posição, overall, potencial, idade, utilidade para o elenco e custo; também monta uma lista curta de alternativas para a prioridade atual.
- `CpuMarketStrategyEngine`: deriva a prioridade e o perfil de mercado do clube durante a janela, com seed estável por carreira/temporada/período e sem adicionar estado persistente ao save.
- `CpuSellingEngine`: decide se um atleta da CPU é negociável considerando profundidade, substitutos, importância, idade, salário, contrato, valor de mercado e situação financeira.
- `CpuFinancialEngine`: limita gasto por operação, preserva reserva de caixa e verifica o impacto da nova folha antes de uma tentativa de contratação.
- `CpuManagerEngine`: orquestra renovações, planejamento dos interesses concorrentes, tentativa de alternativas e no máximo dois negócios por rodada de mercado.
- `CpuMarketNewsEngine`: transforma negócios concluídos em `CareerEvent`, sem criar um segundo sistema de notícias.
- `TransferEngine`: continua sendo o único executor de compra/venda e aplica orçamento, tamanho de elenco, salário e contrato.
- `ContractEngine`: continua sendo a regra central para renovação salarial e duração de contratos.

## Planejamento estratégico por janela

Na `0.1.1.24`, cada clube CPU passa a manter uma prioridade coerente durante a mesma janela de transferências em vez de sortear novamente toda a estratégia a cada rodada. O planejamento é derivado dos dados da carreira e não cria novo campo de save.

- carências emergenciais continuam tendo prioridade absoluta;
- quando existem necessidades próximas, a escolha usa seed estável da carreira, temporada, janela e clube;
- o clube recebe um perfil **oportunista**, **equilibrado** ou **ambicioso** conforme pressão financeira, reputação e margem de caixa/orçamento;
- clubes pressionados favorecem agentes livres e preservação de caixa;
- clubes com maior capacidade financeira podem valorizar mais qualidade/potencial, sem ignorar reserva financeira;
- `CpuRecruitmentEngine` mantém até três alvos para a prioridade;
- se o primeiro alvo for contratado por outro clube, ficar indisponível ou deixar de ser financeiramente viável antes da execução, a CPU pode tentar a alternativa seguinte;
- o limite global de no máximo dois negócios concluídos por rodada continua preservado.

A concorrência pode variar entre rodadas, mas a prioridade e a lista-base do clube permanecem coerentes na mesma janela. Carreiras diferentes podem produzir estratégias diferentes sem tornar o comportamento aleatório ou impossível de reproduzir.

## Venda estratégica

A CPU não disponibiliza automaticamente qualquer jogador que tenha mercado. Antes de uma transferência, o vendedor avalia:

- profundidade mínima da posição;
- existência e qualidade de substitutos;
- importância do jogador no núcleo principal;
- diferença de overall para o nível do clube;
- salário em relação à folha média;
- contrato terminando na temporada atual ou seguinte;
- idade e potencial;
- valor de mercado;
- pressão financeira;
- marcação manual como negociável.

Jogadores-chave sem substituto equivalente ficam protegidos. Excedentes, atletas caros, veteranos e vínculos próximos do fim recebem maior propensão de venda, desde que a profundidade mínima seja preservada.

## Concorrência e aleatoriedade controlada

Os clubes montam seus interesses antes da execução dos negócios. Assim, mais de um clube pode demonstrar interesse no mesmo jogador na mesma rodada, mas o atleta continua podendo ser movimentado apenas uma vez.

A seleção da prioridade e da lista-base de alvos usa seed estável derivada da carreira, temporada, janela e clube. A ordem de disputa entre clubes pode incorporar a rodada, permitindo concorrência diferente sem trocar toda a estratégia do clube. Isso mantém o comportamento reproduzível dentro da mesma carreira, mas evita sequências obrigatoriamente idênticas em carreiras diferentes.

`CpuMarketResult.interests` expõe os interesses planejados e `CpuMarketResult.moves` continua registrando somente os negócios realmente concluídos.

## Comportamento financeiro

Antes de tentar uma contratação, a CPU verifica:

- dinheiro e orçamento de transferências;
- parcela máxima do orçamento que pode ser usada em um único reforço;
- reserva mínima de caixa;
- folha salarial projetada após a contratação;
- urgência real da posição;
- melhoria de qualidade em relação ao elenco atual.

Uma carência emergencial permite maior flexibilidade, mas não autoriza gastar todo o caixa ou assumir salário incompatível com o clube.

## Notícias de mercado

Cada negócio concluído pode gerar no máximo uma notícia persistente no sistema existente de `CareerEvent`. O texto diferencia agente livre, transferência comum, contratação de destaque e jovem de alto potencial. Quando um atleta atende simultaneamente aos critérios de destaque e promessa, overall elevado tem prioridade no título da notícia. Transferências entre clubes mencionam origem, destino e valor, evitando duplicar uma notícia de chegada e outra de saída para a mesma operação.

## Proteções preservadas

- A CPU não compra nem vende automaticamente jogadores do clube controlado pelo usuário.
- Nenhum jogador pode ser movimentado duas vezes na mesma rodada do mercado.
- O vendedor precisa manter `TransferEngine.minimumSquadSize` atletas e a profundidade mínima da posição principal negociada.
- Contratações só ocorrem com a janela aberta.
- Clubes próximos do limite mínimo de elenco continuam recebendo prioridade por meio dos limites centralizados no `TransferEngine`.
- Operações regulares continuam espaçadas para evitar excesso de transferências.
- Não houve mudança de schema do save nem criação de IDs persistidos novos para o mercado CPU.

## Propostas da CPU pelo elenco do usuário

A partir da `0.1.1.23`, o interesse da CPU pelo elenco do usuário deixa de ser apenas informativo e passa a gerar uma negociação real, sem permitir venda automática.

- `CpuUserOfferEngine` escolhe comprador e atleta usando `CpuMarketStrategyEngine`, `CpuSquadNeedsEngine`, `CpuRecruitmentEngine` e `CpuFinancialEngine`, mantendo a proposta alinhada à prioridade atual do comprador.
- A CPU só envia proposta quando a posição é realmente útil para o comprador e a operação respeita caixa, orçamento, folha projetada e teto estratégico.
- Existe no máximo uma proposta recebida ativa por vez, com validade de cinco dias e cooldown para evitar insistência excessiva no mesmo atleta.
- A proposta continua persistida como `CareerEventType.transferOffer`; não foi criada tabela, entidade de save ou estrutura de notícias paralela.
- `TransferController` coordena as ações **Aceitar**, **Recusar** e **Contrapropor**.
- A transferência só é executada por `TransferEngine` depois de aceite explícito do usuário.
- Antes de abrir ou concluir a negociação, a proposta é revalidada contra a situação atual do comprador. Se necessidade, elenco ou finanças mudarem, ela deixa de ser acionável.
- Uma contraproposta dentro do teto pode ser aceita imediatamente. Acima do teto, a CPU pode informar seu valor final; esse valor pode ser aceito ou recusado, sem ciclo infinito de barganha.

A tela **Mercado** e a lista **Notícias e Eventos** apontam para o mesmo evento persistido e abrem o mesmo diálogo de negociação.

## Preparação para futuras ligas

O mercado não deve precisar ser refeito quando novas ligas forem cadastradas. Na `0.1.1.23`, os engines envolvidos nas decisões de mercado trabalham sobre a lista de clubes presente na carreira e tratam `Club.id` como identificador opaco.

Isso significa que a lógica de mercado não depende de:

- prefixo `br-club-*`;
- Série A;
- país Brasil;
- exatamente 20 clubes no universo analisado.

Os limites globais atuais de elenco foram centralizados em `TransferEngine.minimumSquadSize` e `TransferEngine.maximumSquadSize`, e os gatilhos de elenco curto derivam desses valores.

Esta preparação **não significa que regras específicas de cada liga já estejam implementadas**. Quando novas competições entrarem, janelas locais, inscrição, estrangeiros ou outras regras esportivas devem ser fornecidas pelas estruturas de competição e consumidas pelo mercado existente, sem criar engines paralelos por país.


## Encerramento da primeira fase

Com a `0.1.1.24`, a primeira fase do mercado CPU fica coberta por: necessidades, recrutamento de livres, compras entre CPUs, venda estratégica, concorrência, proteção financeira, notícias, propostas negociáveis ao usuário e planejamento por janela com alternativas. Próximos ajustes nesta área devem ser orientados por testes de temporadas longas ou por regras reais das novas competições, evitando adicionar lógica paralela sem evidência.


## Central de Mercado do usuário — 0.1.1.46

A Central de Mercado adicionada na `0.1.1.46` não substitui os engines do mercado CPU. A interface do usuário mantém scouting e estado de negociação em `CareerState`, enquanto a aceitação/execução final continua passando por `TransferEngine`. Dessa forma, limites de elenco, orçamento, contrato e movimentação do jogador continuam centralizados.

O fluxo do usuário possui cinco áreas: **Buscar**, **Observação**, **Negociações**, **Propostas recebidas** e **Histórico**. `PlayerScoutingReport` libera dados gradualmente; `TransferNegotiation` persiste proposta, contraproposta, salário, duração, bônus, parcelas e clubes concorrentes; `TransferInstallmentPayment` registra somente obrigações futuras de acordos parcelados. Agentes livres não geram taxa de transferência nem parcelamento de passe.

Propostas recebidas da CPU continuam usando `CpuUserOfferEngine` e exigem aceite explícito. Não existe venda automática do elenco controlado pelo usuário.

## Planejamento antecipado — 0.1.1.169

Pré-contratos autônomos da CPU de julho a dezembro, inclusive em dias sem partida e na entressafra. O mesmo motor valida salários, luvas, vaga e caixa; somente despesas do clube do usuário entram no seu livro-caixa. Notícias registram acordos, inclusive perda futura de jogador do usuário. Planejamento projeta vencimentos, retornos, obrigações de compra e pré-contratos; não presume renovação ou exercício de opção. A CPU protege três salários mensais dos reforços já acordados nas decisões de compra, renovação e geração/revalidação de propostas; isso é margem de decisão, não débito antecipado. Carência numérica exige posição primária, prioridades sem candidatos viáveis permitem outras posições e o mercado reavalia utilidade antes da execução. Renovações priorizam carência, qualidade e potencial; venda de emprestado é bloqueada e veterano caro com reposição equivalente recebe maior prioridade de venda. Sem novo esquema de save. Limites provisórios: até dois pré-contratos CPU por revisão, dois por clube por temporada, uma assinatura por clube por revisão, revisão nos dias 1, 8, 15, 22 e 29. Cinco testes de regressão adicionados; Flutter/Dart, compilação e balanceamento multitemporada pendentes. Empréstimos CPU-CPU com cláusulas, comportamento e valorização aprofundados, empresários e interface ainda pendentes. Gemini adiado.


## Valorização e comportamento — 0.1.1.170

Correção dos nove lints do workflow 111; valor de mercado revisto a cada cinco participações conforme notas recentes (−2,5% a +3,5%) e na virada conforme evolução técnica, idade e potencial. Contador de jogos aptos sem atuar persistido no JSON, padrão zero em saves antigos, reinício ao atuar, mudar de clube ou iniciar temporada. Após cinco jogos sinaliza busca por espaço no perfil; peso adicional nas vendas CPU, sem remover proteções esportivas. Interesse de transferência permanente considera diferença de reputação, moral, listagem e oportunidades; salário mínimo pode subir em destinos menos desejados. CPU usa o mesmo piso ao buscar alvos de outros clubes e ao gerar propostas ao usuário. Não modifica dinheiro, salários vigentes, cláusulas assinadas nem o schema SQLite. Quatro testes Dart adicionados, ainda não executados. Empréstimos CPU-CPU com cláusulas, comportamento em pré-contratos, empresários, olheiros e interface ampla continuam pendentes. Gemini adiado.


## Empréstimos entre CPU — 0.1.1.171

Empréstimos CPU–CPU com opção ou obrigação de compra, usando a mesma execução de empréstimos e parcelas; revisão nos dias 8 e 22 das janelas, até um negócio por revisão e dois por receptor por temporada. Atletas de até 28 anos, excedentes e úteis ao receptor, com proteção de posições, vagas, pré-contratos e caixa reservado. Taxa de um salário, 75% da folha no receptor, cláusula pelo valor de mercado; obrigação apenas se houver carência numérica e capacidade financeira, senão opção. Histórico persistido; central do usuário filtra negócios de terceiros, noticiados no arquivo da carreira. Pré-contratos consideram interesse no destino e registram comissão de 5% dentro do pacote de duas folhas já cobrado (sem débito adicional), legado assume zero. Relatório completo mostra estatísticas atuais, nota, jogos aptos sem atuar e estimativa de interesse; painel rolável. Quatro testes de regressão adicionados, não executados por ausência de Flutter/Dart. Sem alteração de schema SQLite. Empresários com identidade própria, comissões nas demais operações, histórico global navegável e reforma geral da interface continuam pendentes. Gemini adiado.


## Contratos — 0.1.1.172

Contratos novos e renovados registram luvas totais, comissão de 5% incluída, cláusula de referência de saída (duas vezes o valor de mercado na assinatura, limitada a R$ 1 bilhão) e bônus por vitória de 1% do salário mensal por participante não emprestado. Agências fictícias estáveis por ID do atleta. A cláusula limita a exigência de preço da CPU, sem liberar automaticamente o atleta nem remover as proteções esportivas. Transferências permanentes centralizam o débito das luvas no motor; a CPU paga duas folhas nas compras diretas e novas propostas permanentes ao usuário, respeitando caixa e reservas. Pacotes negociados de valor zero continuam válidos. Compras de empréstimos não geram taxa nova. Pré-contratos preservam comissão e luvas já pagas, termos novos definidos na ativação. Contratos legados ativos não recebem encargos retroativos; JSON compatível sem migração SQLite. Bônus lançado em folha no caixa de ambos os clubes conforme participantes e resultado, com proteção de partida já registrada; não incluído nas projeções fixas. Três testes Dart adicionados, não executados por falta do SDK. Multas de rescisão unilateral, negociação personalizada das cláusulas, comissão específica em empréstimos e revisão do balanceamento continuam pendentes.

## Histórico global — 0.1.1.173

Histórico global consultável com busca por jogador, clube ou operação e filtro do próprio clube. Compras diretas da CPU após a rodada passam a gerar registros concluídos persistentes, deduplicados pelo ID da notícia, sem novos débitos ou reservas. Negociações novas registram nome do atleta e data efetiva da conclusão; registros legados usam a data da proposta explicitamente identificada. Pré-contratos são exibidos pelo início previsto; compras CPU antigas aparecem quando a notícia ainda está disponível. Observação pode ser encerrada e relatórios completos deixam de acumular dias; contraproposta gerada na tentativa de execução recebe novo prazo de cinco dias. Não há reconstrução de negócios antigos apagados, nem trilha independente de retornos e conversões de empréstimo ou reposições automáticas de entressafra. Três testes Dart adicionados, ainda não executados. Sem mudança do schema SQLite. Gemini adiado.

## Interface — 0.1.1.174

Central de transferências com cabeçalho compacto, janela visível e painel financeiro separado, consultando caixa, reservas, orçamento, folha, pré-contratos e vagas no motor existente. Busca dentro da lista, mantida ao trocar de aba, filtros avançados e por posição, ordenação por qualidade (padrão existente), nome ou idade, contagem e limpeza de filtros. Histórico com controles roláveis; contratos com busca por nome/posição, ordenação por vencimento/nome/salário e filtro de vencimento pelos indicadores existentes, sem barra duplicada. Áreas seguras nas telas e folhas modais do mercado. Oculta ação de contraproposta de empréstimo que não executava negociação; não implementa nova regra. Sem alterações no motor financeiro, regras de transferências, saves, recursos, workflow ou Gemini. Testes estruturais adicionados, ainda não executados no Flutter; validação visual em dispositivo e balanceamento multitemporada pendentes.


## Auditoria — 0.1.1.175

Auditoria de encerramento da fase de transferências: compras facultativas da CPU no vencimento passam a preservar três folhas dos pré-contratos e consultar a folha recalculada após outras movimentações do dia. A reposição de entressafra também desconta essa margem. Teste integrado ampliado para cinco campeonatos (2026–2030, 1.900 partidas previstas), com registros de compras CPU, pré-contratos, empréstimos, proteção de vagas, unicidade de vínculos/parcelas, conservação salarial e conciliação contábil. Teste de regressão da opção CPU e atualização da expectativa obsoleta de três notas de release. Sem execução Dart/Flutter neste ambiente; não afirmar que o balanceamento foi aprovado. Sem alteração de schema, recursos, regras de janela ou Gemini.

Planejamento original da 0.1.1.175: expansão dos campeonatos após aprovação do CI. A 0.1.1.176 foi usada para corrigir o workflow 114; a 0.1.1.177 corrigiu o teste do workflow 115; expansão prevista a partir da 0.1.1.178, versionCode 179, após aprovação do CI. Pendências do mercado: multas rescisórias automáticas, negociação personalizada de cláusulas e contrapropostas de empréstimo, comissões próprias de empréstimos, trilha permanente de retornos/conversões e balanceamento confirmado.

## Correção do CI — 0.1.1.176

Correção pontual do workflow Gerar APK 114: `flutter analyze --no-pub` encerrou com código 1 por seis ocorrências de `curly_braces_in_flow_control_structures` em quatro arquivos Dart. Foram adicionadas as chaves aos blocos condicionais, sem modificar condições, retornos, exceções ou valores. Regras de mercado, contratos, finanças, saves, SDK 36, assinatura, atualizador e workflow preservados.

Validação local: comparação textual das alterações, metadados e integridade dos ícones e do ZIP. Flutter/Dart indisponíveis neste ambiente; análise estática completa, testes Dart (incluindo cinco temporadas) e geração dos APKs ainda precisam passar no CI.

Planejamento histórico da 0.1.1.176: expansão dos campeonatos após aprovação do CI. A 0.1.1.177 foi necessária para corrigir o teste do workflow 115. As pendências de mercado da 0.1.1.175 permanecem.


## Correção do CI — 0.1.1.177

O workflow Gerar APK 115 da versão 0.1.1.176 passou na análise estática sem problemas e aprovou 419 de 420 testes. A única falha foi `transfer_ui_structure_test.dart`, que proíbe `ScaffoldMessenger.of` no perfil do jogador. A confirmação da opção de compra de empréstimo foi extraída para `player_market_dialogs.dart`; o resultado usa `showGameNotice`, com sucesso ou falha conforme o retorno real do controlador. A compra continua condicionada à confirmação e usa o mesmo `TransferController.exerciseLoanOption`. O teste original foi preservado e ampliado com verificações da delegação e do aviso. Nenhuma alteração no motor, saves, SDK 36, assinatura, atualizador ou workflow.

Validação local: inspeção das condições do teste estrutural, sincronização de versão, verificação dos ícones e integridade do ZIP. Flutter/Dart indisponíveis neste ambiente; a nova versão ainda precisa passar na análise estática, testes e geração de APK no CI. Os 419 testes aprovados referem-se à versão anterior.

Próxima etapa: após aprovação do CI, expansão dos campeonatos em outro chat, na versão 0.1.1.178, versionCode 179. As pendências de mercado da 0.1.1.175 permanecem; testes integrados aprovados na versão anterior não substituem balanceamento em uso real.
