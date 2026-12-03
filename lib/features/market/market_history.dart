part of 'market_screen.dart';

class _GlobalMarketHistory extends StatefulWidget {
  const _GlobalMarketHistory({required this.career});
  final CareerState career;

  @override
  State<_GlobalMarketHistory> createState() => _GlobalMarketHistoryState();
}

class _GlobalMarketHistoryState extends State<_GlobalMarketHistory> {
  String _query = '';
  bool _onlyMyClub = false;

  @override
  Widget build(BuildContext context) {
    final career = widget.career;
    final clubs = {for (final club in career.clubs) club.id: club.name};
    final players = {
      for (final club in career.clubs)
        for (final player in club.squad) player.id: player.displayName,
      for (final player in career.freeAgents) player.id: player.displayName,
    };
    String clubName(String? id) => id == null ? 'Sem clube' : clubs[id] ?? id;
    bool includesClub(String? from, String? to) => !_onlyMyClub ||
        from == career.userClubId || to == career.userClubId;
    final entries = <({DateTime date, String title, String detail})>[];
    final ids = <String>{};
    for (final item in career.transferNegotiations) {
      if (item.status != TransferNegotiationStatus.completed ||
          !ids.add(item.id) || !includesClub(item.fromClubId, item.toClubId)) {
        continue;
      }
      final name = item.playerName ?? players[item.playerId] ?? item.playerId;
      final route = '${clubName(item.fromClubId)} → ${clubName(item.toClubId)}';
      final date = item.completedAt ?? item.startedAt;
      entries.add((date: date, title: '${item.kind.label} · $name',
        detail: '$route\nTaxa: ${formatMoney(item.fee)} • '
            'Luvas: ${formatMoney(item.signingBonus)}\n'
            '${item.completedAt == null ? 'Proposta de ' : ''}${fullDate(date)}'));
    }
    for (final agreement in career.preContracts) {
      if (!includesClub(agreement.fromClubId, agreement.toClubId)) { continue; }
      final status = switch (agreement.status) {
        PreContractStatus.pending => 'Agendado',
        PreContractStatus.activated => 'Ativado',
        PreContractStatus.cancelled => 'Cancelado',
      };
      entries.add((date: DateTime(agreement.startSeason),
        title: 'Pré-contrato · ${agreement.playerName}',
        detail: '${clubName(agreement.fromClubId)} → ${clubName(agreement.toClubId)}\n'
            '$status • Início previsto: ${agreement.startSeason} • '
            'Luvas: ${formatMoney(agreement.signingBonus)}'));
    }
    // Saves antigos podem ter somente a notícia da compra direta.
    for (final event in career.allNews) {
      if (!event.id.startsWith('cpu-market-') || ids.contains(event.id) ||
          _onlyMyClub) { continue; }
      entries.add((date: event.date, title: event.title,
        detail: '${event.message}\n${fullDate(event.date)} • Arquivo legado'));
    }
    final term = _query.trim().toLowerCase();
    final filtered = entries.where((entry) =>
      '${entry.title} ${entry.detail}'.toLowerCase().contains(term)).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    return ListView.builder(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 24),
      itemCount: filtered.isEmpty ? 2 : filtered.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Column(children: [
            TextFormField(initialValue: _query,
              onChanged: (value) => setState(() => _query = value),
              decoration: const InputDecoration(prefixIcon: Icon(Icons.search),
                hintText: 'Jogador, clube ou operação', isDense: true)),
            Row(children: [
              FilterChip(label: const Text('Meu clube'), selected: _onlyMyClub,
                onSelected: (value) => setState(() => _onlyMyClub = value)),
              const SizedBox(width: 8),
              Expanded(child: Text('${filtered.length} registros', textAlign: TextAlign.end)),
            ]),
          ]);
        }
        if (filtered.isEmpty) {
          return const Padding(padding: EdgeInsets.all(20),
            child: Text('Nenhuma movimentação encontrada.', textAlign: TextAlign.center));
        }
        final entry = filtered[index - 1];
        return Card(child: ListTile(
          leading: const Icon(Icons.swap_horiz_rounded),
          title: Text(entry.title), subtitle: Text(entry.detail),
        ));
      },
    );
  }
}
