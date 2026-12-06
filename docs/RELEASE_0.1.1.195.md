# Tática Manager — 0.1.1.195

Android versionCode: 196 · SDK 36 · pubspec 0.1.1+196

## Copa Nacional — revisão de saves e pós-jogo (0.1.1.195)

- Validação estrutural das fases completas e pendentes: temporada, IDs de jogo, grupos de confronto, quantidade e ordem das pernas, mandos, campo neutro, participantes únicos e placares válidos. Fase posterior antes da conclusão da anterior é rejeitada. Chaveamento completo salvo continua autoritativo (não é sorteado novamente); fases parciais mantêm a recuperação restrita da versão anterior. A verificação ocorre também no fechamento anual, com correção limitada de estado derivado desatualizado e conferência do cadastro de clubes. Não é recuperação universal de saves corrompidos.
- Calendário inicial não recua para o ano anterior; carreira experimental incompleta não atravessa 31/12 sem encerramento. Regras de pênaltis consultadas por temporada da partida. Nenhuma alteração no catálogo ativo ou presets.
- Pós-jogo: pênaltis registrados separados do placar regulamentar, agregado na orientação do jogo de volta, classificação/eliminação e campeão/vice. Resultado regulamentar e regra de recompensa PM preservados. Tela da Copa ganha filtro Meu clube, contagem de jogos por fase e vencedor do confronto. Pênaltis continuam automáticos; não foi criada disputa interativa.
- Testes Dart ampliados até 2028 (469 partidas de Copa em três temporadas sintéticas), avanço diário da CPU, proteção do jogo do usuário, recarga JSON, estrutura de fase, agregado e data inicial. Testes não executados localmente: Flutter/Dart indisponíveis; nenhuma compilação ou log novo recebido. Validações estáticas de versão, ícones, importações e ZIP realizadas. A Copa permanece experimental, pois CI, partida ao vivo, saves reais e equilíbrio financeiro longitudinal ainda precisam ser validados.
- Próxima 0.1.1.196 (versionCode 197): validar CI e APK, corrigir falhas efetivas, executar carreira completa com Copa e verificar finanças e calendário. Não iniciar Mineiro antes de cumprir critérios de ativação. Classificação estadual, formato pós-2026 e valores futuros continuam provisórios; vagas continentais ainda não concedidas.

