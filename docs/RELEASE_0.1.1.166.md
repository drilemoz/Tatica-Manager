# Tática Manager — 0.1.1.166

Android versionCode: 167 · SDK 36

Empréstimos: salário contratual preservado, percentual do receptor persistido e folha efetiva recalculada a partir dos vínculos a cada estado/carregamento. Saves anteriores assumem 100% no receptor. Taxa única compromete caixa e verba nas propostas abertas e movimenta os dois clubes na conclusão, com lançamento no livro-caixa do usuário. A Central permite pedir empréstimos de atletas elegíveis, escolher participação salarial e prazo dentro do contrato; CPU pode oferecer 75% e analisa excedentes. A CPU cedente exige 50% ou taxa equivalente a dois salários nas propostas do usuário. Sem retroatividade e sem nova tabela de banco. Testes Dart adicionados, não executados por falta do SDK no ambiente. Opção/obrigação de compra, pré-contratos, capacidade futura após retorno e balanceamento seguem pendentes.

## Testes

`test/loan_finance_regression_test.dart`: migração de dados, reservas, caixa bilateral, conclusão única, folha mensal, retorno, contratação temporária e validação de prazo/caixa.

## Próximo bloco

Opção e obrigação de compra com reserva persistente, vencimento e contabilização de dívidas; pré-contrato e retorno sem duplicação. Não iniciar Gemini.
