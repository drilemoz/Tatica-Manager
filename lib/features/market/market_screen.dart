import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/state/game_controller.dart';
import '../../app/state/transfer_controller.dart';
import '../../app/widgets/common.dart';
import '../../app/widgets/player_avatar.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../data/competition_catalog.dart';
import '../../domain/club/club.dart';
import '../../domain/player/player.dart';
import '../../domain/season/career_state.dart';
import '../../domain/transfer/market_career.dart';
import '../../domain/transfer/transfer.dart';
import '../../game/transfer/market_career_engine.dart';
import '../../game/player/player_market_behavior_engine.dart';
import '../../game/contract/pre_contract_engine.dart';
import '../../game/contract/contract_engine.dart';
import '../../game/transfer/transfer_engine.dart';
import '../../game/transfer/transfer_window_engine.dart';
import '../player/player_profile_screen.dart';

part 'market_components.dart';
part 'market_dialogs.dart';
part 'market_history.dart';
part 'market_overview.dart';

enum MarketSection { market, observed, negotiations, history }

class MarketScreen extends ConsumerStatefulWidget {
  const MarketScreen({
    super.key,
    this.initialSection = MarketSection.market,
    this.initialTab,
    this.showBackButton = false,
  });

  /// Mantém rotas antigas funcionais: 0=Mercado, 1=Observados e qualquer
  /// aba legada de negociação abre a nova Central de Negociações.
  final int? initialTab;
  final MarketSection initialSection;
  final bool showBackButton;

  @override
  ConsumerState<MarketScreen> createState() => _MarketScreenState();
}

class _MarketScreenState extends ConsumerState<MarketScreen> {
  String query = '';
  PlayerPosition? position;
  _MarketFilters filters = const _MarketFilters();
  final _searchController = TextEditingController();
  late final int _initialTab;
  _MarketSort _sort = _MarketSort.overall;

  @override
  void initState() {
    super.initState();
    final legacy = widget.initialTab;
    _initialTab = legacy == null
        ? widget.initialSection.index
        : legacy == 1
            ? MarketSection.observed.index
            : legacy >= 2
                ? MarketSection.negotiations.index
                : MarketSection.market.index;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final career = ref.watch(gameControllerProvider).career!;
    final windowOpen = TransferWindowEngine.isOpen(career.currentDate);
    final entries = _entries(career);
    final filtered = entries.where((entry) => _matchesFilters(entry, career.season)).toList()
      ..sort((a, b) {
        final result = switch (_sort) {
          _MarketSort.overall => b.player.overall.compareTo(a.player.overall),
          _MarketSort.name => a.player.displayName.compareTo(b.player.displayName),
          _MarketSort.age => a.player.age.compareTo(b.player.age),
        };
        return result != 0 ? result : a.player.id.compareTo(b.player.id);
      });
    final observedEntries = entries
        .where(
          (entry) => career.scoutingReports.any(
            (report) => report.playerId == entry.player.id,
          ),
        )
        .toList()
      ..sort((a, b) {
        final ra = MarketCareerEngine.reportFor(career, a.player.id)!;
        final rb = MarketCareerEngine.reportFor(career, b.player.id)!;
        final level = rb.level.index.compareTo(ra.level.index);
        return level != 0 ? level : b.player.overall.compareTo(a.player.overall);
      });

    return DefaultTabController(
      length: 4,
      initialIndex: _initialTab,
      child: PremiumScaffold(
        safeBottom: true,
        body: Column(
          children: [
            _MarketOverview(
              career: career,
              showBackButton: widget.showBackButton,
            ),
            TabBar(
              isScrollable: true,
              tabs: const [
                Tab(text: 'Mercado'),
                Tab(text: 'Observados'),
                Tab(text: 'Negociações'),
                Tab(text: 'Histórico global'),
              ],
            ),
            Expanded(
              child: TabBarView(
                children: [
                  _SearchTab(
                    entries: filtered,
                    windowOpen: windowOpen,
                    controls: _MarketSearchControls(
                      controller: _searchController,
                      position: position,
                      filters: filters,
                      sort: _sort,
                      count: filtered.length,
                      onQueryChanged: (value) => setState(() => query = value),
                      onPositionChanged: (value) => setState(() => position = value),
                      onSortChanged: (value) => setState(() => _sort = value),
                      onClearFilters: () {
                        _searchController.clear();
                        setState(() {
                          query = '';
                          position = null;
                          filters = const _MarketFilters();
                        });
                      },
                      onAdvanced: () async {
                        final next = await showModalBottomSheet<_MarketFilters>(
                          context: context,
                          useSafeArea: true,
                          isScrollControlled: true,
                          builder: (_) => _MarketFiltersSheet(
                            initial: filters,
                            clubs: career.clubs,
                            nationalities: entries.map((e) => e.player.nationality)
                                .toSet().toList()..sort(),
                          ),
                        );
                        if (next != null && mounted) {
                          setState(() => filters = next);
                        }
                      },
                    ),
                  ),
                  _ScoutingTab(entries: observedEntries),
                  _NegotiationsTab(career: career),
                  _GlobalMarketHistory(career: career),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<_MarketEntry> _entries(CareerState career) {
    final result = <_MarketEntry>[];
    for (final club in career.clubs.where((Club c) => c.id != career.userClubId)) {
      final series = CompetitionCatalog.seriesById(career.nationalLeagueIdForClub(club.id));
      for (final player in club.squad) {
        result.add(
          _MarketEntry(
            player: player,
            club: club,
            free: false,
            seriesId: series.id,
          ),
        );
      }
    }
    for (final player in career.freeAgents) {
      result.add(
        _MarketEntry(
          player: player,
          club: null,
          free: true,
          seriesId: null,
        ),
      );
    }
    return result;
  }

  bool _matchesFilters(_MarketEntry entry, int currentSeason) {
    final term = query.trim().toLowerCase();
    final haystack = [
      entry.player.displayName,
      entry.player.nationality,
      entry.player.primaryPosition.label,
      entry.club?.name ?? 'Sem clube',
    ].join(' ').toLowerCase();
    if (term.isNotEmpty && !haystack.contains(term)) return false;
    if (position != null && entry.player.primaryPosition != position) return false;
    if (filters.nationality != null &&
        entry.player.nationality != filters.nationality) {
      return false;
    }
    if (filters.clubId != null && entry.club?.id != filters.clubId) return false;
    if (filters.seriesId != null && entry.seriesId != filters.seriesId) return false;
    if (filters.freeOnly && !entry.free) return false;
    if (filters.expiringOnly &&
        entry.player.contract.endSeason > currentSeason + 1) {
      return false;
    }
    if (entry.player.age < filters.minAge || entry.player.age > filters.maxAge) {
      return false;
    }
    if (entry.player.overall < filters.minOverall) return false;
    if (entry.player.potential < filters.minPotential) return false;
    if (filters.maxValue > 0 && entry.player.marketValue > filters.maxValue) {
      return false;
    }
    if (filters.maxSalary > 0 && entry.player.salary > filters.maxSalary) {
      return false;
    }
    return true;
  }
}

enum _MarketSort { overall, name, age }

class _MarketSearchControls extends StatelessWidget {
  const _MarketSearchControls({
    required this.controller,
    required this.position,
    required this.filters,
    required this.sort,
    required this.count,
    required this.onQueryChanged,
    required this.onPositionChanged,
    required this.onSortChanged,
    required this.onClearFilters,
    required this.onAdvanced,
  });

  final TextEditingController controller;
  final PlayerPosition? position;
  final _MarketFilters filters;
  final _MarketSort sort;
  final int count;
  final ValueChanged<String> onQueryChanged;
  final ValueChanged<PlayerPosition?> onPositionChanged;
  final ValueChanged<_MarketSort> onSortChanged;
  final VoidCallback onClearFilters;
  final VoidCallback onAdvanced;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Expanded(child: TextField(
            controller: controller,
            onChanged: onQueryChanged,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search_rounded),
              hintText: 'Nome, clube, país ou posição',
              isDense: true,
            ),
          )),
          IconButton(
            tooltip: 'Filtros avançados',
            onPressed: onAdvanced,
            icon: Badge(isLabelVisible: filters.isActive,
              child: const Icon(Icons.filter_alt_outlined)),
          ),
          PopupMenuButton<_MarketSort>(
            tooltip: 'Ordenar jogadores',
            icon: const Icon(Icons.sort_rounded),
            initialValue: sort,
            onSelected: onSortChanged,
            itemBuilder: (_) => const [
              PopupMenuItem(value: _MarketSort.overall, child: Text('Qualidade (padrão)')),
              PopupMenuItem(value: _MarketSort.name, child: Text('Nome')),
              PopupMenuItem(value: _MarketSort.age, child: Text('Mais jovens')),
            ],
          ),
        ]),
        const SizedBox(height: 6),
        SizedBox(height: 46, child: ListView(
          scrollDirection: Axis.horizontal,
          children: [
            ChoiceChip(label: const Text('Todas'), selected: position == null,
              onSelected: (_) => onPositionChanged(null)),
            for (final item in PlayerPosition.values)
              Padding(padding: const EdgeInsets.only(left: 6),
                child: ChoiceChip(label: Text(item.label), selected: position == item,
                  onSelected: (_) => onPositionChanged(item))),
          ],
        )),
        Row(children: [
          Expanded(child: Text('$count jogadores', style: const TextStyle(color: AppColors.muted))),
          if (controller.text.isNotEmpty || position != null || filters.isActive)
            TextButton(onPressed: onClearFilters, child: const Text('Limpar busca e filtros')),
        ]),
        if (filters.isActive)
          Text(filters.summary, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
      ],
    ),
  );
}
