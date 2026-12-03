part of 'market_screen.dart';

/// Compact persistent header; financial details use the existing engine.
class _MarketOverview extends StatelessWidget {
  const _MarketOverview({required this.career, required this.showBackButton});

  final CareerState career;
  final bool showBackButton;

  @override
  Widget build(BuildContext context) {
    final club = career.userClub;
    final open = TransferWindowEngine.isOpen(career.currentDate);
    final freeCash = MarketCareerEngine.availableCash(career, club.id);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 8, 4),
      child: Row(children: [
        if (showBackButton)
          IconButton(tooltip: 'Voltar', onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back_rounded)),
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Transferências', style: Theme.of(context).textTheme.titleLarge),
            Text('${TransferWindowEngine.statusLabel(career.currentDate)} · ${shortDate(career.currentDate)}',
              style: TextStyle(color: open ? AppColors.green : AppColors.warning, fontSize: 12)),
          ],
        )),
        TextButton.icon(
          onPressed: () => showModalBottomSheet<void>(
            context: context, useSafeArea: true, isScrollControlled: true,
            builder: (_) => _MarketFinanceSheet(career: career),
          ),
          icon: Icon(Icons.account_balance_wallet_outlined,
            color: freeCash < 0 ? AppColors.danger : AppColors.green),
          label: const Text('Finanças'),
        ),
      ]),
    );
  }
}

class _MarketFinanceSheet extends StatelessWidget {
  const _MarketFinanceSheet({required this.career});
  final CareerState career;

  @override
  Widget build(BuildContext context) {
    final club = career.userClub;
    final reservedBudget = MarketCareerEngine.reservedTransferBudget(career, club.id);
    final reservedCash = MarketCareerEngine.reservedCash(career, club.id);
    final freeCash = MarketCareerEngine.availableCash(career, club.id);
    final slots = TransferEngine.occupiedSlots(club, career.clubs,
      preContracts: career.pendingPreContractSlots(club.id));
    return SafeArea(child: SingleChildScrollView(
      padding: const EdgeInsets.all(18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          ClubBadge(club: club, size: 38),
          const SizedBox(width: 10),
          Expanded(child: Text(club.name, style: Theme.of(context).textTheme.titleLarge)),
          IconButton(tooltip: 'Fechar', onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close_rounded)),
        ]),
        Text('Temporada ${career.season} · ${CompetitionCatalog.displayNameForId(career.primaryCompetitionId)}'),
        const SizedBox(height: 12),
        _WindowStatus(open: TransferWindowEngine.isOpen(career.currentDate), date: career.currentDate),
        const SizedBox(height: 12),
        SectionCard(child: Column(children: [
          _MarketFinanceLine('Caixa atual', formatMoney(club.money)),
          _MarketFinanceLine('Compromissos e reservas', formatMoney(reservedCash)),
          _MarketFinanceLine('Caixa após reservas', formatMoney(freeCash),
            color: freeCash < 0 ? AppColors.danger : AppColors.green),
          const Divider(),
          _MarketFinanceLine('Orçamento de transferências', formatMoney(club.transferBudget)),
          _MarketFinanceLine('Orçamento reservado', formatMoney(reservedBudget)),
          _MarketFinanceLine('Orçamento não reservado', formatMoney(club.transferBudget - reservedBudget)),
          const Divider(),
          _MarketFinanceLine('Folha mensal atual', formatMoney(club.payroll)),
          _MarketFinanceLine('Pré-contratos / mês', formatMoney(career.pendingPreContractPayroll(club.id))),
          _MarketFinanceLine('Vagas comprometidas', '$slots/${TransferEngine.maximumSquadSize}'),
        ])),
        const SizedBox(height: 8),
        const Text('Caixa e orçamento são limites distintos. Os valores livres não garantem aprovação de uma proposta: o motor ainda verifica as demais condições.',
          style: TextStyle(color: AppColors.muted, fontSize: 12)),
      ]),
    ));
  }
}

class _MarketFinanceLine extends StatelessWidget {
  const _MarketFinanceLine(this.label, this.value, {this.color});
  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(children: [
      Expanded(child: Text(label)),
      const SizedBox(width: 12),
      Flexible(child: Text(value, textAlign: TextAlign.end,
        style: TextStyle(fontWeight: FontWeight.w800, color: color))),
    ]),
  );
}
