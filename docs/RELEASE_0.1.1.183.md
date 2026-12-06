# Release 0.1.1.183 — versionCode 184

## Série C — integração esportiva (0.1.1.183)

- Novas carreiras com configuração explícita carregam as três divisões conectadas; a liga do usuário permanece completa. A API legada da A e saves existentes mantêm a composição original.
- A C usa 19 rodadas em turno único (190 jogos), oito classificados em dois quadrangulares de ida e volta (24 jogos), dois acessos por grupo e final de ida e volta (2 jogos). As tabelas dos grupos começam zeradas. Calendário total A/B/C: 950 jogos iniciais, 980 após fases adicionais. Geração por regras e IDs estáveis, sem substituir partidas existentes. Referência: regulamento CBF 2026 citado na fundação abaixo.
- Quatro clubes trocam de divisão entre B e C na virada, além das quatro trocas A/B. Até a Série D existir, a C mantém 20 clubes em todas as temporadas e não rebaixa seus dois últimos; a expansão oficial de 2027/2028 permanece informativa. Não são criados clubes extras.
- Final por agregado e mando de volta pela campanha acumulada. Empate agregado recebe desempate simulado determinístico provisório, exibido na classificação; ainda não há disputa de pênaltis jogável nem placar de pênaltis. Critérios adicionais de cartões e sorteio oficial, recuperação de jogos ausentes dos grupos/final, classificação final histórica e premiação específica por fase permanecem pendentes.
- Economia inicial fictícia da C: TV R$ 50–100 mil por rodada regular, patrocínios novos a 25% da referência A, prêmio regular R$ 250 mil–1,5 milhão após a conclusão das fases. Meta inicial de quadrangulares. Sem balanceamento medido; ajustar na próxima entrega.
- Testes de regressão incluem grupos, acesso B/C e duas viradas com placares sintéticos. Validação local de metadados, ícones e ZIP; não executados Flutter/Dart nem APK (SDK ausente). Próxima 0.1.1.184 (versionCode 185): integração administrativa e estabilidade da C, desempate/registro de final, auditoria do CI.

