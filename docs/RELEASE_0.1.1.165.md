# Tática Manager 0.1.1.165

Android versionCode: 166.

Primeira etapa da reforma do mercado: validade de cinco dias para respostas e acordos, encerramento de propostas ao fechar a janela ou mudar o vínculo, IDs únicos por tentativa, revalidação de caixa e orçamento reservado, teto esportivo/financeiro da CPU, proteção de alvos em negociação e conclusão de empréstimos com validação do prazo e caixa. Sem mudança de schema. Flutter/Android e balanceamento de múltiplas temporadas pendentes.

## Decisões de design

- Janelas existentes mantidas: janeiro–abril e julho–setembro. Acordos não concluídos expiram no fechamento; renovações independem da janela.
- Cinco dias após a resposta/aceite; sem alteração retroativa do caixa.
- Empréstimo mantém 100% do salário no receptor nesta entrega; divisão salarial, opções/obrigações e pré-contratos ficam para próxima etapa.
- Mantidos SDK 36, workflow, assinatura, APKs por ABI, central de atualização e pacote opcional.

## Validação

Verificação de metadados via tool/versioning.py, integridade ZIP e revisão estática manual. Testes Dart de regressão adicionados; Flutter analyze/test e APKs não executados neste ambiente sem Flutter/Dart. Nenhum log de CI anexado.
