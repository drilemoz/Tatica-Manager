# Tática Manager — 0.1.1.176

Android versionCode 177. Base 0.1.1.175.

Correção pontual do workflow Gerar APK 114: `flutter analyze --no-pub` encerrou com código 1 por seis ocorrências de `curly_braces_in_flow_control_structures` em quatro arquivos Dart. Foram adicionadas as chaves aos blocos condicionais, sem modificar condições, retornos, exceções ou valores. Regras de mercado, contratos, finanças, saves, SDK 36, assinatura, atualizador e workflow preservados.

## Ocorrências do log

- `lib/game/contract/pre_contract_engine.dart`: linha 70 da base.
- `lib/game/cpu/cpu_pre_contract_engine.dart`: linhas 48, 82 e 110 da base.
- `lib/game/cpu/cpu_recruitment_engine.dart`: linha 230 da base.
- `lib/game/cpu/cpu_selling_engine.dart`: linha 123 da base.

## Validação

Validação local: comparação textual das alterações, metadados e integridade dos ícones e do ZIP. Flutter/Dart indisponíveis neste ambiente; análise estática completa, testes Dart (incluindo cinco temporadas) e geração dos APKs ainda precisam passar no CI.

Próxima etapa: após aprovação do CI, expansão dos campeonatos em outro chat na versão 0.1.1.177, versionCode 178. As pendências de mercado e balanceamento da 0.1.1.175 permanecem.
