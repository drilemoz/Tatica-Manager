# Tática Manager — 0.1.1.175

Android versionCode 176. Base 0.1.1.174.

Auditoria de encerramento da fase de transferências: compras facultativas da CPU no vencimento passam a preservar três folhas dos pré-contratos e consultar a folha recalculada após outras movimentações do dia. A reposição de entressafra também desconta essa margem. Teste integrado ampliado para cinco campeonatos (2026–2030, 1.900 partidas previstas), com registros de compras CPU, pré-contratos, empréstimos, proteção de vagas, unicidade de vínculos/parcelas, conservação salarial e conciliação contábil. Teste de regressão da opção CPU e atualização da expectativa obsoleta de três notas de release. Sem execução Dart/Flutter neste ambiente; não afirmar que o balanceamento foi aprovado. Sem alteração de schema, recursos, regras de janela ou Gemini.

Próxima fase: expansão dos campeonatos em outro chat, versão 0.1.1.176, versionCode 177. Antes de expandir, executar o CI e corrigir eventuais falhas. Pendências do mercado: multas rescisórias automáticas, negociação personalizada de cláusulas e contrapropostas de empréstimo, comissões próprias de empréstimos, trilha permanente de retornos/conversões e balanceamento confirmado.

## Validação

Executar `flutter analyze --no-pub`, `flutter test --no-pub` e o workflow Gerar APK. O teste de cinco temporadas é um exercício automatizado preparado, não uma simulação executada nesta entrega. Não alterar parâmetros de balanceamento sem resultados.
