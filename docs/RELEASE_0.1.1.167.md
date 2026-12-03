# Tática Manager — 0.1.1.167

Android versionCode: 168 · SDK 36

Cláusulas de empréstimo: opção facultativa exercida pelo usuário no perfil antes do vencimento, sem reserva de compra até o exercício; obrigação de compra reserva caixa e verba desde a proposta e cria parcela persistente no ato da assinatura. Na maturidade o vínculo se torna definitivo, com dívida pendente se faltar caixa. A CPU avalia opção recebida na maturidade, mas ainda não gera propostas com cláusulas. Preço mínimo para cedente CPU: valor de mercado; salário definitivo fixado na proposta, contrato até o fim do segundo ano após a compra. Cláusulas acordadas podem ser executadas fora das janelas normais. Taxa, folha compartilhada e saves legados preservados, sem migração de schema. Cinco testes Dart adicionados, não executados neste ambiente sem SDK. Pré-contratos, reserva de vagas para retorno, geração de cláusulas pela CPU e balanceamento multitemporada pendentes. Gemini permanece adiado.

## Validação

`test/loan_purchase_clause_test.dart`: serialização, reserva e liquidação bilateral, compra facultativa, expiração, falta de caixa, pagamento único e legado. Sem Flutter/Dart disponível; execução do CI e testes de múltiplas temporadas pendentes.

## Continuidade

0.1.1.168: pré-contratos, capacidade futura de elenco e geração de cláusulas CPU.
