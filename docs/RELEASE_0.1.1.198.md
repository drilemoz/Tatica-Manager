# Tática Manager — 0.1.1.198

Android versionCode: 199 · SDK 36 · pubspec 0.1.1+199

## Correção do CI 118 (0.1.1.198)

- Log GitHub Actions `Gerar APK` nº 118, de 06/12/2026: versão 0.1.1.197 / build 198; Flutter 3.47.1; análise estática sem diagnósticos. Resultado: 478 testes aprovados e um reprovado (`career_hub_upgrade_test.dart`, linha 22), por expectativa textual antiga de `LeagueEngine.rebuildStandings`. APK não chegou a ser gerado.
- O repositório já utiliza `CompetitionStateEngine.rebuild` com estado, clubes e partidas da competição primária; o motor encaminha tabelas regulares ao motor de liga e trata grupos e eliminatórias. Atualizada a verificação do teste para exigir a chamada, os argumentos, a extração de standings e a posição do clube no resumo. Mantidas as demais verificações do hub; nenhum teste removido ou ignorado. Código esportivo, financeiro, SQLite e workflow inalterados.
- O CI 118 aprovou os testes da Copa Nacional, incluindo simulação sintética de 2026–2028, avanço diário, persistência, disciplina, calendário e liquidação financeira. Isso não substitui o teste em Android nem validação de todas as combinações de carreiras. Copa permanece experimental, com classificação estadual e regulamentos futuros provisórios.
- Verificação local: correspondência textual das novas expectativas com o repositório, metadados, ícones e integridade do ZIP; Flutter/Dart não disponíveis, portanto nova análise, suíte e APK pendentes. Próxima 0.1.1.199 (versionCode 200): confirmar CI e testar carreira experimental antes da liberação normal e do Mineiro.

