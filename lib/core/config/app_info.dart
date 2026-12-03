class ReleaseNote {
  const ReleaseNote({required this.version, required this.title, required this.changes});

  final String version;
  final String title;
  final List<String> changes;
}

abstract final class AppInfo {
  static const String version = '0.1.1.164';
  static const String contactEmail = 'adriedson@outlook.com';
  static const String pixKey = 'adriedson@outlook.com';

  static const List<ReleaseNote> recentReleases = [
    ReleaseNote(
      version: '0.1.1.164',
      title: 'Validação integrada da economia',
      changes: [
        'Parcelas da virada do ano usam o exercício correto.',
        'Conciliação de orçamentos após partidas e viradas de temporada.',
        'Teste integrado de duas temporadas e fechamento do último jogo CPU.',
      ],
    ),
    ReleaseNote(
      version: '0.1.1.163',
      title: 'Auditoria das parcelas',
      changes: [
        'Evita liquidação duplicada de parcelas de transferências.',
        'Prioriza vencimentos antigos e ignora cobranças inválidas.',
        'Alinha reservas e previsão de caixa com as dívidas únicas.',
      ],
    ),
    ReleaseNote(
      version: '0.1.1.162',
      title: 'Patrocínios e previsão de caixa',
      changes: [
        'Cotas anuais de patrocínio sem perdas de arredondamento e sem duplicação por categoria.',
        'Projeção de 30 dias considera custos atuais e parcelas pendentes.',
        'Receitas extraordinárias ficam fora da média recorrente.',
      ],
    ),
  ];
}
