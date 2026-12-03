class ReleaseNote {
  const ReleaseNote({required this.version, required this.title, required this.changes});

  final String version;
  final String title;
  final List<String> changes;
}

abstract final class AppInfo {
  static const String version = '0.1.1.152';
  static const String contactEmail = 'adriedson@outlook.com';
  static const String pixKey = 'adriedson@outlook.com';

  static const List<ReleaseNote> recentReleases = [
    ReleaseNote(
      version: '0.1.1.152',
      title: 'APKs independentes e economia dos clubes',
      changes: [
        'Cada arquitetura tem seu próprio Artifact de download.',
        'Clubes da CPU recebem receitas e pagam despesas nas partidas processadas.',
        'Lançamentos financeiros usam a data da partida.',
      ],
    ),
    ReleaseNote(
      version: '0.1.1.151',
      title: 'Correção da geração de APK',
      changes: [
        'Usa as ferramentas Android SDK do runner sem o pacote obsoleto tools.',
        'Valida Android 36 e Build Tools antes da compilação.',
        'Atualiza os testes de interface para refletir os ajustes da versão anterior.',
      ],
    ),
    ReleaseNote(
      version: '0.1.1.150',
      title: 'Interface e geração de APK',
      changes: [
        'Letras e ícones maiores em Mais e Configurações.',
        'Cinco atalhos na Home e melhor aproveitamento da área de escalação.',
        'Corrige a configuração do Android SDK no workflow de APK.',
      ],
    ),
  ];
}
