class ReleaseNote {
  const ReleaseNote({required this.version, required this.title, required this.changes});

  final String version;
  final String title;
  final List<String> changes;
}

abstract final class AppInfo {
  static const String version = '0.1.1.177';
  static const String contactEmail = 'adriedson@outlook.com';
  static const String pixKey = 'adriedson@outlook.com';

  static const List<ReleaseNote> recentReleases = [
    ReleaseNote(
      version: '0.1.1.177',
      title: 'Correção da interface de empréstimos',
      changes: [
        'Centraliza a confirmação da opção de compra nos diálogos do jogador.',
        'Exibe o resultado da compra em um aviso padrão do jogo.',
        'Preserva o motor de transferências e o teste estrutural do mercado.',
      ],
    ),
    ReleaseNote(
      version: '0.1.1.176',
      title: 'Correção da análise estática',
      changes: [
        'Corrige seis ocorrências de blocos condicionais sem chaves.',
        'Preserva as regras de contratos e do mercado CPU.',
        'Mantém a análise estática obrigatória no workflow Android.',
      ],
    ),
    ReleaseNote(
      version: '0.1.1.175',
      title: 'Auditoria do mercado e integração financeira',
      changes: [
        'Proteção da reserva salarial na compra facultativa e entressafra.',
        'Teste integrado ampliado para cinco temporadas.',
        'Documentação de continuidade para expansão dos campeonatos.',
      ],
    ),
    ReleaseNote(
      version: '0.1.1.174',
      title: 'Central de transferências e contratos',
      changes: [
        'Cabeçalho compacto e painel financeiro com reservas e vagas.',
        'Busca, filtros, ordenação e histórico com controles roláveis.',
        'Contratos com busca, ordenação e filtro de vencimento simplificado.',
      ],
    ),
    ReleaseNote(
      version: '0.1.1.173',
      title: 'Histórico global e observação',
      changes: [
        'Registro persistente das compras diretas da CPU.',
        'Consulta global com busca e filtro do próprio clube.',
        'Encerramento de observação e prazo de contraproposta.',
      ],
    ),
    ReleaseNote(
      version: '0.1.1.172',
      title: 'Contratos e comissões',
      changes: [
        'Agências fictícias, luvas e comissões registradas no contrato.',
        'Cláusula de saída e bônus por vitória dos participantes.',
        'Luvas da CPU e débito centralizado de assinaturas.',
      ],
    ),
    ReleaseNote(
      version: '0.1.1.171',
      title: 'Mercado CPU, empresários e olheiros',
      changes: [
        'Empréstimos entre clubes da CPU com cláusulas e reservas financeiras.',
        'Pré-contratos com interesse no destino e comissão dentro das luvas.',
        'Relatórios completos com desempenho e interesse estimado.',
      ],
    ),
    ReleaseNote(
      version: '0.1.1.170',
      title: 'Valorização e comportamento dos jogadores',
      changes: [
        'Valor de mercado por desempenho, idade e potencial.',
        'Busca por oportunidades e interesse nas transferências permanentes.',
        'Correção de nove lints apontados no workflow 111.',
      ],
    ),
    ReleaseNote(
      version: '0.1.1.169',
      title: 'Planejamento e pré-contratos da CPU',
      changes: [
        'Pré-contratos autônomos com luvas e planejamento da próxima temporada.',
        'Proteção salarial futura, prioridades e alternativas de contratação.',
        'Renovações estratégicas e proteção dos atletas emprestados.',
      ],
    ),
    ReleaseNote(
      version: '0.1.1.168',
      title: 'Pré-contratos e vagas futuras',
      changes: [
        'Assinatura antecipada com luvas e ativação após o vencimento.',
        'Vagas reservadas para retornos e compromissos de elenco.',
        'Propostas de empréstimo da CPU com opção ou obrigação de compra.',
      ],
    ),
    ReleaseNote(
      version: '0.1.1.167',
      title: 'Opção e obrigação de compra',
      changes: [
        'Cláusula facultativa com exercício pelo perfil do atleta.',
        'Obrigação de compra com reserva financeira e parcela persistente.',
        'Conversão do vínculo e manutenção de dívidas vencidas.',
      ],
    ),
    ReleaseNote(
      version: '0.1.1.166',
      title: 'Empréstimos e folha compartilhada',
      changes: [
        'Divisão do salário contratual entre cedente e receptor.',
        'Taxa única com reserva de caixa e verba, e registro contábil.',
        'Propostas de empréstimo do usuário com prazo e participação salarial.',
      ],
    ),
    ReleaseNote(
      version: '0.1.1.165',
      title: 'Reforma estrutural do mercado',
      changes: [
        'Validade, vínculo e identificadores únicos nas negociações.',
        'Revalidação financeira e esportiva das compras da CPU.',
        'Proteção de alvos em negociação e conclusão segura de empréstimos.',
      ],
    ),
  ];
}
