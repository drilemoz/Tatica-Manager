# Tática Manager 0.1.1.151 — Correção do workflow 105

- Corrige a falha `Failed to find package 'tools'` removendo a ação setup-android v3.
- Localiza o sdkmanager por caminho absoluto quando necessário; verifica Android 36, aapt, aapt2 e apksigner.
- Evita instalar componentes do SDK já presentes.
- Atualiza testes de interface que ainda exigiam dimensões e layout anteriores.
- Mantém os quatro APKs, assinatura, sistema de atualizações e motor do jogo.

Android versionCode: 152. Compilação real e execução dos testes Flutter pendentes no CI.
