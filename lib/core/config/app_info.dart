class ReleaseNote {
  const ReleaseNote({required this.version, required this.title, required this.changes});

  final String version;
  final String title;
  final List<String> changes;
}

abstract final class AppInfo {
  static const String version = '0.1.1.150';
  static const String contactEmail = 'adriedson@outlook.com';
  static const String pixKey = 'adriedson@outlook.com';

  static const List<ReleaseNote> recentReleases = [
    ReleaseNote(
      version: '0.1.1.150',
      title: 'Interface e geração de APK',
      changes: [
        'Letras e ícones maiores em Mais e Configurações.',
        'Cinco atalhos na Home e melhor aproveitamento da área de escalação.',
        'Corrige a configuração do Android SDK no workflow de APK.',
      ],
    ),
    ReleaseNote(
      version: '0.1.1.149',
      title: 'Distribuição AL Sistemas',
      changes: [
        'Nova identidade Android e SDK 36.',
        'APKs por arquitetura e publicação no GitHub Releases.',
        'Central de atualizações com download e verificação de integridade.',
      ],
    ),
    ReleaseNote(
      version: '0.1.1.148',
      title: 'Locução oficial sem fallback',
      changes: [
        'Remove o fallback para a voz TTS antiga do Android nos eventos da partida.',
        'Converte as 15 locuções oficiais para WAV PCM 48 kHz estéreo para maior compatibilidade.',
        'Se uma locução oficial falhar, o evento fica sem voz em vez de usar uma voz diferente.',
      ],
    ),
  ];
}
