class ReleaseNote {
  const ReleaseNote({required this.version, required this.title, required this.changes});

  final String version;
  final String title;
  final List<String> changes;
}

abstract final class AppInfo {
  static const String version = '0.1.1.199';
  static const String contactEmail = 'adriedson@outlook.com';
  static const String pixKey = 'adriedson@outlook.com';

  static const List<ReleaseNote> recentReleases = [
    ReleaseNote(version: '0.1.1.199', title: 'Correção de leitura SQLite', changes: [
      'Leitura de pacotes e saves grandes em blocos limitados de 128 KiB.',
      'Preservados banco, personalizações e formatos de save; nova tentativa na criação de carreira.',
      'SQL verificado localmente; CI e Android pendentes.',
    ]),
    ReleaseNote(version: '0.1.1.198', title: 'Correção do CI 118', changes: [
      'Atualizado teste do resumo de carreira para o motor de competições atual.',
      'CI anterior: análise sem avisos e 478 testes aprovados.',
      'Copa experimental; novo CI e testes Android pendentes.',
    ]),
    ReleaseNote(version: '0.1.1.197', title: 'Correção do CI 117', changes: [
      'Corrigidos 16 avisos de blocos condicionais em oito arquivos Dart.',
      'Regras esportivas, finanças e workflow preservados.',
      'Copa experimental; novo CI e testes no Android pendentes.',
    ]),
    ReleaseNote(version: '0.1.1.196', title: 'Copa Nacional — compilação de teste', changes: [
      'APK experimental opcional por execução manual do GitHub Actions, sem publicação oficial.',
      'Opt-in na criação de carreira Mundo amplo e reconciliação detalhada das fases salvas.',
      'Catálogo normal preservado; validação Flutter e Android pendente.',
    ]),
    ReleaseNote(version: '0.1.1.195', title: 'Copa Nacional — revisão e pós-jogo', changes: [
      'Validação de confrontos salvos e proteção do fechamento anual.',
      'Pênaltis, agregado, classificados e filtro Meu clube.',
      'Testes ampliados até 2028; ativação pública ainda pendente de CI.',
    ]),
    ReleaseNote(version: '0.1.1.194', title: 'Copa Nacional — estabilidade e diretoria', changes: [
      'Recuperação de partidas futuras, descanso e limite de calendário por fase.',
      'Meta da Copa na confiança da diretoria e identificação de estádio neutro.',
      'Testes sintéticos de duas temporadas; ativação pública pendente de validação.',
    ]),
    ReleaseNote(version: '0.1.1.193', title: 'Copa Nacional — economia e consulta', changes: [
      'Cotas de 2026, premiação da final e bilheteria líquida compartilhada.',
      'Consulta experimental por fase, histórico e meta esportiva independente.',
      'Vagas continentais de referência; ativação pública ainda pendente de validação.',
    ]),
    ReleaseNote(version: '0.1.1.192', title: 'Copa Nacional — integração interna', changes: [
      'Qualificação persistida, avanço diário e resolução de CPU no calendário compartilhado.',
      'Final sem vantagem de mando, disciplina entre fases e histórico anual.',
      'Formato provisório de 128 participantes desde 2027; Copa ainda não liberada no seletor.',
    ]),
    ReleaseNote(version: '0.1.1.191', title: 'Motor esportivo da Copa Nacional', changes: [
      'Qualificação provisória por IDs e sorteios das nove fases de 2026.',
      'Calendário compartilhado, progressão, pênaltis e reconstrução das fases.',
      'Copa permanece bloqueada até a integração com as carreiras.',
    ]),
    ReleaseNote(version: '0.1.1.190', title: 'Série C ampliada e fundação da Copa Nacional', changes: [
      'Série C de 28 clubes: dois grupos de 14 em turno e returno, fases finais provisórias.',
      'Tabelas, fechamento financeiro, seis descensos e compatibilidade com calendários legados.',
      'Copa Nacional 2026: regras de nove fases, 126 vagas e 155 jogos; ainda não ativada.',
    ]),
    ReleaseNote(version: '0.1.1.189', title: 'Série D jogável e virada C/D', changes: [
      'Série D opcional nas novas carreiras; grupos e eliminatórias na classificação.',
      'Seis acessos e reposição provisória de clubes; Série C com 24 e depois 28 participantes.',
      'Saves anteriores mantêm as divisões carregadas; formato C de 2028 ainda provisório.',
    ]),
    ReleaseNote(
      version: '0.1.1.188',
      title: 'Administração e economia da Série D',
      changes: [
        'Cotas por fase e patrocínios nas dez rodadas de grupos.',
        'Histórico definitivo de campeão e acessos, sem repetir pagamentos.',
        'Objetivos da diretoria e pool provisório de reservas; ativação ainda bloqueada.',
      ],
    ),
    ReleaseNote(
      version: '0.1.1.187',
      title: 'Motor esportivo da Série D',
      changes: [
        'Classificações por grupo, chaves regionais e quartas por campanha.',
        'Pênaltis nas eliminatórias e vantagem regulamentar nos playoffs.',
        'Resultado final, seis acessos e planejamento validado da expansão C/D.',
      ],
    ),
    ReleaseNote(
      version: '0.1.1.186',
      title: 'Fundação modular da Série D',
      changes: [
        '96 clubes fictícios, pacote opcional de nomes e 16 grupos regionais.',
        'Gerador de calendário inicial e chaveamento de 64 classificados.',
        'Amplia o banco padrão preservando saves; Série D ainda em preparação.',
      ],
    ),
    ReleaseNote(
      version: '0.1.1.185',
      title: 'Regulamento e estabilidade da Série C',
      changes: [
        'Desempates por cartões e confronto direto conforme a fase.',
        'Zera amarelos ao iniciar quadrangulares, mantendo suspensões.',
        'Pênaltis automáticos registrados e recuperação de partidas futuras.',
      ],
    ),
    ReleaseNote(
      version: '0.1.1.184',
      title: 'Administração e economia da Série C',
      changes: [
        'Classificação final, bônus por fase e registro de campeões e acessos.',
        'Cotas de TV nas fases decisivas, metas de acesso e salários iniciais ajustados.',
        'Histórico persistente evita repetir prêmios; planejamento da transição com a Série D.',
      ],
    ),
    ReleaseNote(
      version: '0.1.1.183',
      title: 'Integração esportiva da Série C',
      changes: [
        'Habilita 60 clubes nas três divisões e troca quatro clubes entre B e C.',
        'Gera quadrangulares e final em ida e volta com classificação independente.',
        'Mantém formato de 20 clubes até a Série D e usa desempate simulado provisório.',
      ],
    ),
    ReleaseNote(
      version: '0.1.1.182',
      title: 'Fundação da Série C',
      changes: [
        'Adiciona 20 clubes fictícios e pacote opcional de nomes da Série C.',
        'Prepara quadrangulares, final e projeção de participantes por temporada.',
        'Amplia bancos antigos sem expandir carreiras existentes; Série C ainda bloqueada.',
      ],
    ),
    ReleaseNote(
      version: '0.1.1.181',
      title: 'Estabilidade da Série B',
      changes: [
        'Classificação regular independente dos playoffs e restauração de pernas futuras.',
        'Acessos confirmados na tabela e progresso correto das fases.',
        'Otimizações de calendário e testes de duas viradas de temporada.',
      ],
    ),
    ReleaseNote(
      version: '0.1.1.180',
      title: 'Economia e diretoria por divisão',
      changes: [
        'Cotas de TV, premiações e novos patrocínios específicos da Série B.',
        'Metas de acesso e playoffs, orçamento por divisão e preservação dos contratos vigentes.',
        'Premiações da fase regular sem duplicar cotas nos playoffs.',
      ],
    ),
    ReleaseNote(
      version: '0.1.1.179',
      title: 'Integração esportiva da Série B',
      changes: [
        'Ativa a Série B nas novas carreiras e gera calendários independentes.',
        'Adiciona playoffs de acesso e troca de clubes entre divisões.',
        'Preserva as carreiras antigas; Série C e finanças específicas ainda pendentes.',
      ],
    ),
    ReleaseNote(
      version: '0.1.1.178',
      title: 'Fundação da Série B',
      changes: [
        'Adiciona 20 clubes fictícios e pacote opcional de nomes reais.',
        'Permite editar e importar as divisões independentemente.',
        'Prepara regras de acesso e playoffs; carreira da Série B ainda bloqueada.',
      ],
    ),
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
