import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/state/game_controller.dart';
import '../../app/widgets/common.dart';
import '../../core/theme/app_colors.dart';
import '../../domain/player/player.dart';
import '../../game/contract/contract_engine.dart';
import '../../game/contract/contract_lifecycle_engine.dart';
import '../player/player_market_dialogs.dart';
import '../player/player_profile_screen.dart';
import 'contracts_components.dart';

class ContractsScreen extends ConsumerStatefulWidget {
  const ContractsScreen({super.key});

  @override
  ConsumerState<ContractsScreen> createState() => _ContractsScreenState();
}

enum _ContractSort { expiry, name, salary }

class _ContractsScreenState extends ConsumerState<ContractsScreen> {
  ContractListFilter filter = ContractListFilter.all;
  _ContractSort _sort = _ContractSort.expiry;
  String _query = '';


  @override
  Widget build(BuildContext context) {
    final career = ref.watch(gameControllerProvider).career!;
    final playerHolders = <String, String>{};
    final players = <Player>[];
    for (final club in career.clubs) {
      for (final player in club.squad) {
        final belongsToUser =
            (club.id == career.userClubId && player.loan == null) ||
                player.loan?.parentClubId == career.userClubId;
        if (!belongsToUser) continue;
        players.add(player);
        playerHolders[player.id] = club.id;
      }
    }
    players.sort((a, b) {
      final result = switch (_sort) {
        _ContractSort.expiry => a.contract.endSeason.compareTo(b.contract.endSeason),
        _ContractSort.name => a.displayName.compareTo(b.displayName),
        _ContractSort.salary => b.salary.compareTo(a.salary),
      };
      return result != 0 ? result : a.id.compareTo(b.id);
    });
    final statuses = {
      for (final player in players)
        player.id: _statusFor(player, career.season),
    };
    final risk = statuses.values.where((status) => status == ContractVisualStatus.risk).length;
    final attention = statuses.values.where((status) => status == ContractVisualStatus.attention).length;
    final safe = statuses.values.where((status) => status == ContractVisualStatus.safe).length;
    final squadValue = players.fold<int>(0, (sum, player) => sum + player.marketValue);
    final visible = players.where((player) {
      final term = _query.trim().toLowerCase();
      if (!'${player.displayName} ${player.primaryPosition.label}'.toLowerCase().contains(term)) {
        return false;
      }
      final status = statuses[player.id]!;
      return switch (filter) {
        ContractListFilter.all => true,
        ContractListFilter.risk => status == ContractVisualStatus.risk,
        ContractListFilter.attention => status == ContractVisualStatus.attention,
        ContractListFilter.safe => status == ContractVisualStatus.safe,
      };
    }).toList(growable: false);

    return PremiumScaffold(
      safeBottom: true,
      appBar: GameTopBar(
        title: 'Contratos',
        subtitle: 'Temporada ${career.season}',
      ),
      body: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 28),
        children: [
          ContractsOverviewCard(
            total: players.length,
            risk: risk,
            attention: attention,
            safe: safe,
            payroll: career.userClub.payroll,
            squadValue: squadValue,
            onStatusSelected: (value) => setState(() => filter = value),
          ),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: TextField(
              onChanged: (value) => setState(() => _query = value),
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search_rounded),
                hintText: 'Nome ou posição', isDense: true,
              ),
            )),
            PopupMenuButton<_ContractSort>(
              tooltip: 'Ordenar contratos',
              icon: const Icon(Icons.sort_rounded),
              initialValue: _sort,
              onSelected: (value) => setState(() => _sort = value),
              itemBuilder: (_) => const [
                PopupMenuItem(value: _ContractSort.expiry, child: Text('Vencimento')),
                PopupMenuItem(value: _ContractSort.name, child: Text('Nome')),
                PopupMenuItem(value: _ContractSort.salary, child: Text('Maior salário')),
              ],
            ),
          ]),
          Row(children: [
            Expanded(child: Text('${visible.length} de ${players.length} contratos · ${filter.label}',
              style: const TextStyle(color: AppColors.muted))),
            if (filter != ContractListFilter.all)
              TextButton(onPressed: () => setState(() => filter = ContractListFilter.all),
                child: const Text('Todos')),
          ]),
          if (visible.isEmpty)
            const SectionCard(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 18),
                child: Center(
                  child: Text(
                    'Nenhum contrato corresponde à busca e ao filtro.',
                    style: TextStyle(color: AppColors.muted),
                  ),
                ),
              ),
            )
          else
            ...visible.map(
              (player) {
                final holderId = playerHolders[player.id] ?? career.userClubId;
                final holder = career.clubs.firstWhere(
                  (club) => club.id == holderId,
                );
                final loanedOut =
                    player.loan?.parentClubId == career.userClubId &&
                        holder.id != career.userClubId;
                return ContractPlayerCard(
                  player: player,
                  status: statuses[player.id]!,
                  loanedOut: loanedOut,
                  loanedTo: loanedOut ? holder.shortName : null,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => PlayerProfileScreen(
                        playerId: player.id,
                        clubId: holderId,
                      ),
                    ),
                  ),
                  onRenew: () => showRenewPlayerDialog(
                    context,
                    ref,
                    player,
                    ContractEngine.expectedSalary(player),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  static ContractVisualStatus _statusFor(Player player, int season) {
    if (ContractLifecycleEngine.expiresThisSeason(player, season)) {
      return ContractVisualStatus.risk;
    }
    if (ContractLifecycleEngine.expiresNextSeason(player, season)) {
      return ContractVisualStatus.attention;
    }
    return ContractVisualStatus.safe;
  }
}
