part of 'market_screen.dart';

class _MarketFiltersSheet extends StatefulWidget {
  const _MarketFiltersSheet({
    required this.initial,
    required this.clubs,
    required this.nationalities,
  });

  final _MarketFilters initial;
  final List<Club> clubs;
  final List<String> nationalities;

  @override
  State<_MarketFiltersSheet> createState() => _MarketFiltersSheetState();
}

class _MarketFiltersSheetState extends State<_MarketFiltersSheet> {
  late String? nationality = widget.initial.nationality;
  late String? clubId = widget.initial.clubId;
  late String? seriesId = widget.initial.seriesId;
  late RangeValues age = RangeValues(
    widget.initial.minAge.toDouble(),
    widget.initial.maxAge.toDouble(),
  );
  late double minOverall = widget.initial.minOverall.toDouble();
  late double minPotential = widget.initial.minPotential.toDouble();
  late int maxValue = widget.initial.maxValue;
  late int maxSalary = widget.initial.maxSalary;
  late bool freeOnly = widget.initial.freeOnly;
  late bool expiringOnly = widget.initial.expiringOnly;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          18,
          14,
          18,
          18 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'FILTROS AVANÇADOS',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String?>(
                initialValue: nationality,
                decoration: const InputDecoration(labelText: 'País / nacionalidade'),
                items: [
                  const DropdownMenuItem<String?>(value: null, child: Text('Todos')),
                  ...widget.nationalities.map(
                    (value) => DropdownMenuItem<String?>(
                      value: value,
                      child: Text(value),
                    ),
                  ),
                ],
                onChanged: (value) => setState(() => nationality = value),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String?>(
                initialValue: clubId,
                decoration: const InputDecoration(labelText: 'Clube'),
                items: [
                  const DropdownMenuItem<String?>(value: null, child: Text('Todos')),
                  ...widget.clubs.map(
                    (club) => DropdownMenuItem<String?>(
                      value: club.id,
                      child: Text(club.name),
                    ),
                  ),
                ],
                onChanged: (value) => setState(() => clubId = value),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String?>(
                initialValue: seriesId,
                decoration: const InputDecoration(labelText: 'Liga'),
                items: [
                  const DropdownMenuItem<String?>(value: null, child: Text('Todas')),
                  ...CompetitionCatalog.allSeries.where((series) => series.careerEnabled).map(
                    (series) => DropdownMenuItem<String?>(
                      value: series.id,
                      child: Text(CompetitionCatalog.displayNameFor(series)),
                    ),
                  ),
                ],
                onChanged: (value) => setState(() => seriesId = value),
              ),
              const SizedBox(height: 12),
              Text('Idade ${age.start.round()}–${age.end.round()}'),
              RangeSlider(
                values: age,
                min: 15,
                max: 45,
                divisions: 30,
                labels: RangeLabels(
                  '${age.start.round()}',
                  '${age.end.round()}',
                ),
                onChanged: (value) => setState(() => age = value),
              ),
              Text('Overall mínimo ${minOverall.round()}'),
              Slider(
                value: minOverall,
                min: 35,
                max: 95,
                divisions: 60,
                onChanged: (value) => setState(() => minOverall = value),
              ),
              Text('Potencial mínimo ${minPotential.round()}'),
              Slider(
                value: minPotential,
                min: 35,
                max: 99,
                divisions: 64,
                onChanged: (value) => setState(() => minPotential = value),
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<int>(
                initialValue: maxValue,
                decoration: const InputDecoration(labelText: 'Valor máximo'),
                items: const [
                  DropdownMenuItem(value: 0, child: Text('Sem limite')),
                  DropdownMenuItem(value: 1000000, child: Text('R\$ 1 mi')),
                  DropdownMenuItem(value: 5000000, child: Text('R\$ 5 mi')),
                  DropdownMenuItem(value: 10000000, child: Text('R\$ 10 mi')),
                  DropdownMenuItem(value: 25000000, child: Text('R\$ 25 mi')),
                  DropdownMenuItem(value: 50000000, child: Text('R\$ 50 mi')),
                ],
                onChanged: (value) => setState(() => maxValue = value ?? 0),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<int>(
                initialValue: maxSalary,
                decoration: const InputDecoration(labelText: 'Salário máximo'),
                items: const [
                  DropdownMenuItem(value: 0, child: Text('Sem limite')),
                  DropdownMenuItem(value: 10000, child: Text('R\$ 10 mil')),
                  DropdownMenuItem(value: 25000, child: Text('R\$ 25 mil')),
                  DropdownMenuItem(value: 50000, child: Text('R\$ 50 mil')),
                  DropdownMenuItem(value: 100000, child: Text('R\$ 100 mil')),
                  DropdownMenuItem(value: 250000, child: Text('R\$ 250 mil')),
                ],
                onChanged: (value) => setState(() => maxSalary = value ?? 0),
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Somente jogadores livres'),
                value: freeOnly,
                onChanged: (value) => setState(() => freeOnly = value),
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Contrato próximo do fim'),
                value: expiringOnly,
                onChanged: (value) => setState(() => expiringOnly = value),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(
                    _MarketFilters(
                      nationality: nationality,
                      clubId: clubId,
                      seriesId: seriesId,
                      minAge: age.start.round(),
                      maxAge: age.end.round(),
                      minOverall: minOverall.round(),
                      minPotential: minPotential.round(),
                      maxValue: maxValue,
                      maxSalary: maxSalary,
                      freeOnly: freeOnly,
                      expiringOnly: expiringOnly,
                    ),
                  ),
                  child: const Text('Aplicar filtros'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> _showPlayerMarketSheet(
  BuildContext context,
  WidgetRef ref, {
  required _MarketEntry entry,
  required PlayerScoutingReport? report,
  required bool windowOpen,
}) async {
  final player = entry.player;
  final career = ref.read(gameControllerProvider).career;
  final hasPreContract = career?.preContractPlayerIds.contains(player.id) ?? false;
  final canPreContract = career != null && PreContractEngine.eligible(career, player.id);
  final canRequestLoan = career != null && entry.club?.id != career.userClubId &&
      MarketCareerEngine.canLoanPlayer(career, player, entry.club);
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
        child: SingleChildScrollView(
          child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                PlayerAvatar(
                  player: player,
                  size: 62,
                  accentColor: entry.club == null
                      ? AppColors.green
                      : Color(entry.club!.colors.primaryHex),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        player.displayName,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        '${entry.club?.name ?? 'Sem clube'} • ${player.primaryPosition.label} • ${player.age} anos',
                        style: const TextStyle(color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _KnowledgeLine(player: player, report: report),
            const SizedBox(height: 8),
            Text(
              report == null
                  ? 'Ainda não observado. Inicie o scouting para revelar avaliação, valor, salário e potencial gradualmente.'
                  : '${report.level.label} • ${report.daysObserved} dia(s) de observação.',
              style: const TextStyle(color: AppColors.muted, fontSize: 11),
            ),
            if (report?.level == ScoutingLevel.complete) ...[
              const SizedBox(height: 7),
              Text(
                'Salário atual ${formatMoney(player.salary)} • contrato até ${player.contract.endSeason} • condição ${player.condition}% • fadiga ${player.fatigue}%',
                style: const TextStyle(fontSize: 11),
              ),
            ],
            if (report?.level == ScoutingLevel.complete) ...[
              const SizedBox(height: 8),
              Text('Temporada: ${player.stats.appearances} jogos • ${player.stats.minutes} min • ${player.stats.goals} gols • ${player.stats.assists} assistências'),
              Text('Nota média: ${player.stats.appearances == 0 ? 'sem amostra' : player.stats.averageRating.toStringAsFixed(2)} • ${player.matchesWithoutOpportunity} jogos aptos sem atuar'),
              if (career != null)
                Text('Interesse no seu clube: ${PlayerMarketBehaviorEngine.moveInterest(player, career.userClub, entry.club)}/100 (estimativa local)'),
            ],
            if (hasPreContract) const Text('Pré-contrato já assinado.', style: TextStyle(color: AppColors.warning)),
            if (player.loan != null) ...[
              const SizedBox(height: 7),
              Text(
                'Este atleta está emprestado até ${player.loan!.endsAt.day.toString().padLeft(2, '0')}/${player.loan!.endsAt.month.toString().padLeft(2, '0')}/${player.loan!.endsAt.year} e não pode ser negociado agora.',
                style: const TextStyle(color: AppColors.warning, fontSize: 11),
              ),
            ],
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (entry.club != null)
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.of(sheetContext).pop();
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => PlayerProfileScreen(
                            playerId: player.id,
                            clubId: entry.club!.id,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.person_rounded),
                    label: const Text('Ver jogador'),
                  ),
                if (report == null)
                  FilledButton.icon(
                    onPressed: () async {
                      final result = await ref
                          .read(transferControllerProvider)
                          .startScouting(player.id);
                      if (sheetContext.mounted) Navigator.of(sheetContext).pop();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(result.message)),
                        );
                      }
                    },
                    icon: const Icon(Icons.visibility_rounded),
                    label: const Text('Observar'),
                  ),
                if (report != null)
                  OutlinedButton.icon(
                    onPressed: () async {
                      final saved = await ref.read(transferControllerProvider).stopScouting(player.id);
                      if (sheetContext.mounted) {
                        if (saved) {
                          Navigator.of(sheetContext).pop();
                        } else {
                          ScaffoldMessenger.of(sheetContext).showSnackBar(
                            const SnackBar(content: Text('Não foi possível salvar.')),
                          );
                        }
                      }
                    },
                    icon: const Icon(Icons.visibility_off_outlined),
                    label: const Text('Parar observação'),
                  ),
                if (canPreContract)
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.of(sheetContext).pop();
                      _showPreContractDialog(context, ref, player);
                    },
                    icon: const Icon(Icons.event_available_outlined),
                    label: const Text('Pré-contrato'),
                  ),
                if (report != null && canRequestLoan)
                  OutlinedButton.icon(
                    onPressed: !windowOpen ? null : () {
                      Navigator.of(sheetContext).pop();
                      _showLoanProposalDialog(context, ref, player);
                    },
                    icon: const Icon(Icons.swap_horiz_rounded),
                    label: const Text('Empréstimo'),
                  ),
                if (report != null)
                  FilledButton.icon(
                    onPressed: !windowOpen || player.loan != null || hasPreContract
                        ? null
                        : () {
                            Navigator.of(sheetContext).pop();
                            _showNegotiationDialog(
                              context,
                              ref,
                              entry: entry,
                            );
                    },
                    icon: const Icon(Icons.handshake_rounded),
                    label: Text(player.loan == null ? 'Negociar' : 'Emprestado'),
                  ),
              ],
            ),
          ],
          ),
        ),
      ),
    ),
  );
}

Future<void> _showLoanProposalDialog(
  BuildContext context, WidgetRef ref, Player player,
) async {
  final career = ref.read(gameControllerProvider).career;
  if (career == null) return;
  final date = career.currentDate;
  final ends = [DateTime(date.year, 12, 31), DateTime(date.year + 1, 6, 30)]
      .where((end) => end.isAfter(date) &&
          !end.isAfter(DateTime(player.contract.endSeason, 12, 31))).toList();
  if (ends.isEmpty) return;
  var end = ends.first;
  var share = 75;
  var sending = false;
  final fee = TextEditingController(text: '0');
  var purchaseKind = LoanPurchaseKind.none;
  final purchaseFee = TextEditingController(text: '${player.marketValue}');
  await showDialog<void>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(builder: (context, setState) {
      final monthly = player.salary * share ~/ 100;
      return AlertDialog(
        title: const Text('Proposta de empréstimo'),
        content: SingleChildScrollView(child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(player.displayName),
            const SizedBox(height: 12),
            DropdownButtonFormField<DateTime>(
              initialValue: end,
              decoration: const InputDecoration(labelText: 'Até'),
              items: [for (final value in ends) DropdownMenuItem(
                value: value, child: Text('${value.day}/${value.month}/${value.year}'))],
              onChanged: sending ? null : (value) {
                if (value != null) setState(() => end = value);
              },
            ),
            const SizedBox(height: 12),
            Text('Seu clube paga $share% do salário'),
            Slider(value: share.toDouble(), min: 0, max: 100, divisions: 4,
                label: '$share%', onChanged: sending ? null : (value) =>
                    setState(() => share = value.round())),
            Text('Seu clube: ${formatMoney(monthly)}/mês'),
            Text('Clube de origem: ${formatMoney(player.salary - monthly)}/mês'),
            const SizedBox(height: 12),
            TextField(controller: fee, enabled: !sending,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Taxa única (R\$)')),
            const SizedBox(height: 8),
            DropdownButtonFormField<LoanPurchaseKind>(
              initialValue: purchaseKind,
              decoration: const InputDecoration(labelText: 'Cláusula de compra'),
              items: [for (final kind in LoanPurchaseKind.values)
                DropdownMenuItem(value: kind, child: Text(kind.label))],
              onChanged: sending ? null : (value) {
                if (value != null) setState(() => purchaseKind = value);
              },
            ),
            if (purchaseKind != LoanPurchaseKind.none) ...[
              TextField(controller: purchaseFee, enabled: !sending,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: r'Preço da compra (R$)')),
              Text('Contrato definitivo: salário de ${formatMoney(player.salary)}/mês, até o fim do segundo ano após a compra.'),
            ],
            Text(switch (purchaseKind) {
              LoanPurchaseKind.none => 'O atleta retorna ao fim do acordo.',
              LoanPurchaseKind.option => 'Compra facultativa antes do vencimento, no perfil do jogador. Não reserva caixa.',
              LoanPurchaseKind.obligation => 'Compra automática no vencimento. Valor reservado desde a proposta; dívida registrada ao assinar.',
            }),
          ],
        )),
        actions: [
          TextButton(onPressed: sending ? null : () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancelar')),
          FilledButton(onPressed: sending ? null : () async {
            final amount = int.tryParse(fee.text.trim());
            final buyAmount = purchaseKind == LoanPurchaseKind.none
                ? 0 : int.tryParse(purchaseFee.text.trim());
            if (amount == null || amount < 0 || buyAmount == null ||
                (purchaseKind != LoanPurchaseKind.none && buyAmount <= 0)) {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Informe valores válidos para a taxa e a compra.')));
              return;
            }
            setState(() => sending = true);
            final result = await ref.read(transferControllerProvider).startLoanNegotiation(
              playerId: player.id, fee: amount, borrowerSalaryPercent: share, endDate: end,
              purchaseKind: purchaseKind, purchaseFee: buyAmount,
            );
            if (!dialogContext.mounted) return;
            if (result.accepted) {
              Navigator.of(dialogContext).pop();
            } else {
              setState(() => sending = false);
            }
            if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result.message)));
          }, child: const Text('Enviar')),
        ],
      );
    }),
  );
  fee.dispose();
  purchaseFee.dispose();
}

Future<void> _showNegotiationDialog(
  BuildContext context,
  WidgetRef ref, {
  required _MarketEntry? entry,
  TransferNegotiation? existing,
}) async {
  if (entry == null) return;
  final player = entry.player;
  final feeController = TextEditingController(
    text: '${entry.free ? 0 : (existing?.counterFee ?? existing?.fee ?? player.marketValue)}',
  );
  final salaryController = TextEditingController(
    text: '${existing?.counterSalary ?? existing?.salary ?? player.salary}',
  );
  final bonusController = TextEditingController(
    text: '${existing?.signingBonus ?? (player.salary * 2)}',
  );
  var years = existing?.contractYears ?? 3;
  var installments = existing?.installments ?? 1;
  await showDialog<void>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setDialogState) => AlertDialog(
        title: Text(existing == null ? 'Enviar proposta' : 'Revisar proposta'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                player.displayName,
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: feeController,
                enabled: !entry.free,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: entry.free ? 'Valor da transferência (agente livre)' : 'Valor da transferência',
                  helperText: entry.free ? 'Sem taxa de transferência; negocie salário e bônus.' : null,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: salaryController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Salário mensal'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: bonusController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Bônus de assinatura'),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<int>(
                initialValue: years,
                decoration: const InputDecoration(labelText: 'Duração'),
                items: List.generate(
                  5,
                  (index) => DropdownMenuItem(
                    value: index + 1,
                    child: Text('${index + 1} ano(s)'),
                  ),
                ),
                onChanged: (value) =>
                    setDialogState(() => years = value ?? years),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<int>(
                initialValue: entry.free ? 1 : installments,
                decoration: const InputDecoration(labelText: 'Parcelas'),
                items: List.generate(
                  4,
                  (index) => DropdownMenuItem(
                    value: index + 1,
                    child: Text('${index + 1} parcela(s)'),
                  ),
                ),
                onChanged: entry.free
                    ? null
                    : (value) => setDialogState(
                          () => installments = value ?? installments,
                        ),
              ),
              const SizedBox(height: 9),
              const Text(
                'A resposta não é instantânea: o clube e o jogador analisam a proposta ao avançar os dias.',
                style: TextStyle(color: AppColors.muted, fontSize: 11),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () async {
              final fee = int.tryParse(feeController.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
              final salary = int.tryParse(salaryController.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
              final bonus = int.tryParse(bonusController.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
              final result = existing == null
                  ? await ref.read(transferControllerProvider).startMarketNegotiation(
                        playerId: player.id,
                        fee: fee,
                        salary: salary,
                        years: years,
                        signingBonus: bonus,
                        installments: entry.free ? 1 : installments,
                      )
                  : await ref.read(transferControllerProvider).reviseMarketNegotiation(
                        negotiationId: existing.id,
                        fee: fee,
                        salary: salary,
                        years: years,
                        signingBonus: bonus,
                        installments: entry.free ? 1 : installments,
                      );
              if (dialogContext.mounted) Navigator.of(dialogContext).pop();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(result.message)),
                );
              }
            },
            child: Text(existing == null ? 'Enviar' : 'Reenviar'),
          ),
        ],
      ),
    ),
  );
  feeController.dispose();
  salaryController.dispose();
  bonusController.dispose();
}

Future<void> _showRenewalNegotiationDialog(
  BuildContext context,
  WidgetRef ref, {
  required Player? player,
  required TransferNegotiation existing,
}) async {
  if (player == null) return;
  final salaryController = TextEditingController(
    text: '${existing.counterSalary ?? existing.salary}',
  );
  var years = existing.contractYears;
  await showDialog<void>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setDialogState) => AlertDialog(
        title: const Text('Revisar renovação'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                player.displayName,
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: salaryController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Salário mensal'),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<int>(
                initialValue: years,
                decoration: const InputDecoration(labelText: 'Duração'),
                items: List.generate(
                  5,
                  (index) => DropdownMenuItem(
                    value: index + 1,
                    child: Text('${index + 1} ano(s)'),
                  ),
                ),
                onChanged: (value) =>
                    setDialogState(() => years = value ?? years),
              ),
              const SizedBox(height: 9),
              const Text(
                'A nova proposta será respondida ao avançar os dias. As luvas são calculadas com base no salário combinado.',
                style: TextStyle(color: AppColors.muted, fontSize: 11),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () async {
              final salary = int.tryParse(
                    salaryController.text.replaceAll(RegExp(r'[^0-9]'), ''),
                  ) ??
                  0;
              final result = await ref
                  .read(transferControllerProvider)
                  .reviseMarketNegotiation(
                    negotiationId: existing.id,
                    fee: 0,
                    salary: salary,
                    years: years,
                    signingBonus: salary * 2,
                    installments: 1,
                  );
              if (dialogContext.mounted) Navigator.of(dialogContext).pop();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(result.message)),
                );
              }
            },
            child: const Text('Reenviar'),
          ),
        ],
      ),
    ),
  );
  salaryController.dispose();
}

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}

Future<void> _showPreContractDialog(BuildContext context, WidgetRef ref, Player player) async {
  final career = ref.read(gameControllerProvider).career;
  if (career == null) return;
  final seller = career.clubs.where((c) => c.id == player.clubId).firstOrNull;
  var salary = (seller == null ? ContractEngine.expectedSalary(player) :
      PreContractEngine.interestSalary(player, career.userClub, seller)).toString();
  var years = 2;
  final confirmed = await showDialog<bool>(context: context,
    builder: (dialogContext) => StatefulBuilder(builder: (context, setState) => AlertDialog(
      title: Text('Pré-contrato — ${player.displayName}'),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Chegada em janeiro de ${career.season + 1}, sem taxa de transferência. As luvas são pagas agora.'),
        TextFormField(initialValue: salary, keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Salário mensal (R\$)'),
          onChanged: (value) => setState(() => salary = value)),
        DropdownButtonFormField<int>(initialValue: years,
          decoration: const InputDecoration(labelText: 'Anos de contrato'),
          items: [for (var y = 1; y <= 5; y++) DropdownMenuItem(value: y, child: Text('$y'))],
          onChanged: (value) => setState(() => years = value ?? 2)),
        const SizedBox(height: 8),
        Text('Pacote imediato: ${formatMoney((int.tryParse(salary) ?? 0) * 2)} (comissão incluída: ${formatMoney(PreContractEngine.agentCommission((int.tryParse(salary) ?? 0) * 2))})'),
        const Text('Acordo definitivo, sujeito à validação local de salário, caixa e vagas.'),
      ])),
      actions: [TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancelar')),
        FilledButton(onPressed: (int.tryParse(salary) ?? 0) <= 0 ? null :
          () => Navigator.pop(dialogContext, true), child: const Text('Assinar'))],
    )));
  if (confirmed != true || !context.mounted) return;
  final result = await ref.read(transferControllerProvider).signPreContract(player.id,
    salary: int.tryParse(salary) ?? 0, years: years);
  if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result.message)));
}
