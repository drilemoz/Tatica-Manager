class ReleaseNote {
  const ReleaseNote({required this.version, required this.title, required this.changes});

  final String version;
  final String title;
  final List<String> changes;
}

abstract final class AppInfo {
  static const String version = '0.1.1.158';
  static const String contactEmail = 'adriedson@outlook.com';
  static const String pixKey = 'adriedson@outlook.com';

  static const List<ReleaseNote> recentReleases = [
    ReleaseNote(
      version: '0.1.1.158',
      title: 'Correções do CI e proteção de caixa',
      changes: [
        'Correção dos dois lints do workflow 108.',
        'Renovações da CPU preservam três folhas mensais e respeitam empréstimos.',
        'Verbas de transferências de todos os clubes reconciliadas diariamente.',
      ],
    ),
    ReleaseNote(
      version: '0.1.1.157',
      title: 'Base opcional e otimização',
      changes: [
        'Importação opcional do banco comunitário Brasileirão 2026.',
        'Músicas e locuções compactadas; arte de interface otimizada.',
        'Limites departamentais reconciliados com o caixa livre no avanço diário.',
      ],
    ),
    ReleaseNote(
      version: '0.1.1.156',
      title: 'Premiações e receitas da liga',
      changes: [
        'Premiação simulada por classificação final da Série A para todos os clubes.',
        'Cotas de TV variáveis por torcida e desempenho.',
        'Alertas de caixa comprometido e previsão sem premiações extraordinárias.',
      ],
    ),
  ];
}
