# Tática Manager 0.1.1.173 — versionCode 174

Histórico global consultável com busca por jogador, clube ou operação e filtro do próprio clube. Compras diretas da CPU após a rodada passam a gerar registros concluídos persistentes, deduplicados pelo ID da notícia, sem novos débitos ou reservas. Negociações novas registram nome do atleta e data efetiva da conclusão; registros legados usam a data da proposta explicitamente identificada. Pré-contratos são exibidos pelo início previsto; compras CPU antigas aparecem quando a notícia ainda está disponível. Observação pode ser encerrada e relatórios completos deixam de acumular dias; contraproposta gerada na tentativa de execução recebe novo prazo de cinco dias. Não há reconstrução de negócios antigos apagados, nem trilha independente de retornos e conversões de empréstimo ou reposições automáticas de entressafra. Três testes Dart adicionados, ainda não executados. Sem mudança do schema SQLite. Gemini adiado.

## Validação

Versionamento, ícones e integridade do ZIP; Flutter analyze, Flutter test e APK pendentes por falta do SDK.

## Continuidade

Próxima: 0.1.1.174, versionCode 175 — reformulação da interface de transferências e contratos; 175 auditoria e testes. Expansão dos campeonatos em outro chat.
