# Distribuição Android — AL Sistemas

Identificador `alsistemas.taticamanager`, compileSdk/targetSdk 36. O nome Dart continua `tatica_manager` para preservar imports. O Android trata a instalação antiga como outro aplicativo; exporte dados antes da mudança quando disponível. A plataforma Android existente é obrigatória, não regenere por template.

## GitHub Actions

O único workflow continua em `.github/workflows/flutter-ci.yml`, com nome **Gerar APK**. Valida versão, ícones, análise estática e testes antes de compilar quatro APKs. Cada alvo é compilado separadamente com `--target-platform` (sem `--split-per-abi`) para manter o mesmo versionCode em todos, inclusive universal, permitindo mudar de arquitetura sem offsets artificiais. O script `tool/release_apks.py` inspeciona pacote, versão, SDK, bibliotecas nativas, assinatura e SHA-256 dos arquivos reais.

- `TaticaManager-armeabi-v7a.apk`: ARM 32 bits.
- `TaticaManager-arm64-v8a.apk`: ARM 64 bits.
- `TaticaManager-x86_64.apk`: x86 64 bits.
- `TaticaManager-universal.apk`: as três arquiteturas.

Cada APK fica em um Artifact independente, nomeado com a versão e a ABI. O job de publicação baixa e reúne os quatro Artifacts. Somente main, sem PR, com os quatro Secrets de assinatura, publica `v<VERSION>` no GitHub Releases com os APKs e `update.json`. Não sobrescreva uma release: incremente VERSION e build. A build recebe `github.repository` por `--dart-define=UPDATE_REPOSITORY=...`; localmente o padrão é adriedsonlemoz/Tatica-Manager. O repositório de distribuição deve ser público para acesso anônimo.

## Central de atualização

Disponível na Central de Carreiras e Configurações. Ao abrir, verifica a release mais recente; o botão permite consultar novamente. Seleciona a ABI preferencial informada pelo Android. Usa o manifesto `releases/latest/download/update.json` e baixa o APK do tag exato `v<VERSION>`. O arquivo contém schema, packageId, version, versionCode, notas, ABI, nome, tamanho e SHA-256. O download parcial fica no diretório privado `filesDir/updates`, pode ser pausado, retomado (Range HTTP, ou reiniciado se o servidor não suportar) e excluído. Ao sair da tela, a transferência é interrompida. Não roda em segundo plano. Confirma tamanho e SHA-256 antes de habilitar instalação. O canal nativo confere identificador e versão superior, usa FileProvider e solicita autorização do Android; o instalador do sistema verifica assinatura e exige confirmação. Não há instalação silenciosa. Apenas as notas da release remota atual aparecem na central; o histórico de três releases permanece em Sobre.

A primeira instalação deve vir de uma release assinada com a chave persistente; APKs de teste com chave debug não podem ser atualizados pela chave oficial. Não distribua a chave nem altere sua assinatura. A versão 0.1.1.151 remove setup-android v3 após a falha do workflow 105. O script `tool/setup_android_sdk.sh` usa o SDK do runner, verifica os componentes instalados e instala somente os necessários quando ausentes. A compilação real no CI e os testes em aparelho permanecem pendentes.
