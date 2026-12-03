class ReleaseNote {
  const ReleaseNote({required this.version, required this.title, required this.changes});

  final String version;
  final String title;
  final List<String> changes;
}

abstract final class AppInfo {
  static const String version = '0.1.1.156';
  static const String contactEmail = 'adriedson@outlook.com';
  static const String pixKey = 'adriedson@outlook.com';

  static const List<ReleaseNote> recentReleases = [
    ReleaseNote(
      version: '0.1.1.156',
      title: 'Premiações e receitas da liga',
      changes: [
        'Premiação simulada por classificação final da Série A para todos os clubes.',
        'Cotas de TV variáveis por torcida e desempenho.',
        'Alertas de caixa comprometido e previsão sem premiações extraordinárias.',
      ],
    ),
    ReleaseNote(
      version: '0.1.1.155',
      title: 'Finanças entre temporadas',
      changes: [
        'Salários e parcelas processados durante o intervalo entre temporadas.',
        'Reposição de elenco da CPU com controle de caixa e luvas.',
        'Limite de orçamento e correção dos retornos de empréstimos da CPU.',
      ],
    ),
    ReleaseNote(
      version: '0.1.1.154',
      title: 'Mercado e caixa livre',
      changes: [
        'Clubes CPU respeitam reservas nas contratações e renovações.',
        'Orçamentos e investimentos consideram parcelas e propostas abertas.',
        'Painel mostra limites efetivos de gasto por departamento.',
      ],
    ),
  ];
}
