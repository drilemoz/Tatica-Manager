# Tática Manager 0.1.1.163

Parcelas de transferência são deduplicadas por ID, priorizando registros já pagos. Vencimentos válidos são processados por data e ID; parcelas sem caixa permanecem pendentes (outras parcelas disponíveis podem ser pagas). Valores não positivos, IDs vazios e pagamentos ao próprio clube não movimentam caixa. Reservas, previsão e entressafra usam a mesma deduplicação. Transferências para o próprio clube são rejeitadas. Sem ajuste retroativo de saldos; registros conflitantes com o mesmo ID mantêm o primeiro, salvo se houver registro pago. Testes Flutter pendentes.

Android versionCode: 164.
