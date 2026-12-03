import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/state/game_controller.dart';
import '../../app/widgets/common.dart';
import '../../core/theme/app_colors.dart';
import '../calendar/calendar_screen.dart';
import '../assistant/technical_assistant_screen.dart';
import '../clubs/clubs_screen.dart';
import '../contracts/contracts_screen.dart';
import '../finances/finances_screen.dart';
import '../inbox/inbox_screen.dart';
import '../medical/medical_department_screen.dart';
import '../rewards/rewards_screen.dart';
import '../season/season_history_screen.dart';
import '../settings/settings_screen.dart';
import '../standings/standings_screen.dart';
import '../stadium/stadium_screen.dart';
import '../statistics/statistics_screen.dart';
import '../tactics/tactics_screen.dart';
import '../youth/youth_academy_screen.dart';

class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key, this.showBackButton = false});

  final bool showBackButton;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final career = ref.watch(gameControllerProvider).career!;
    final items = <({IconData icon, String label, String subtitle, Widget page})>[
      (icon: Icons.shield_rounded, label: 'Clubes', subtitle: 'Elencos, estádios e jogadores', page: const ClubsScreen()),
      (icon: Icons.calendar_month_rounded, label: 'Calendário', subtitle: 'Datas, rodadas e resultados', page: const CalendarScreen()),
      (icon: Icons.leaderboard_rounded, label: 'Classificação', subtitle: 'Tabela completa da competição', page: const StandingsScreen()),
      if (career.managerEmployed)
        (icon: Icons.tune_rounded, label: 'Táticas', subtitle: 'Mentalidade, pressão e ritmo', page: const TacticsScreen()),
      if (career.managerEmployed)
        (icon: Icons.psychology_alt_rounded, label: 'Auxiliar técnico', subtitle: 'IA de treino, escalação e tática', page: const TechnicalAssistantScreen()),
      if (career.managerEmployed)
        (icon: Icons.description_rounded, label: 'Contratos', subtitle: 'Renovações e salários', page: const ContractsScreen()),
      if (career.managerEmployed)
        (icon: Icons.account_balance_wallet_rounded, label: 'Finanças', subtitle: 'Receitas e despesas', page: const FinancesScreen()),
      if (career.managerEmployed)
        (icon: Icons.stadium_rounded, label: 'Estádio', subtitle: 'Setores, receitas e áreas comerciais', page: const StadiumScreen()),
      if (career.managerEmployed)
        (icon: Icons.school_rounded, label: 'Categoria de base', subtitle: 'Jovens, potencial e promoção', page: const YouthAcademyScreen()),
      if (career.managerEmployed)
        (icon: Icons.medical_services_rounded, label: 'Departamento médico', subtitle: 'Lesões, recuperação, fadiga e risco', page: const MedicalDepartmentScreen()),
      (icon: Icons.mail_rounded, label: 'Caixa de entrada', subtitle: 'Mensagens, propostas e avisos', page: const InboxScreen()),
      (icon: Icons.query_stats_rounded, label: 'Estatísticas', subtitle: 'Gols, assistências e desempenho', page: const StatisticsScreen()),
      (icon: Icons.workspace_premium_rounded, label: 'Recompensas', subtitle: 'PM, desafios e conquistas', page: const RewardsScreen()),
      (icon: Icons.history_rounded, label: 'Carreira do técnico', subtitle: 'Trajetória, clubes, vagas e propostas', page: const SeasonHistoryScreen()),
      (icon: Icons.settings_rounded, label: 'Configurações', subtitle: 'Save e preferências', page: const SettingsScreen()),
    ];
    return PremiumScaffold(
      body: ListView(padding: const EdgeInsets.fromLTRB(14, 12, 14, 20), children: [
        Row(
          children: [
            if (showBackButton) ...[
              IconButton(
                tooltip: 'Voltar',
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.arrow_back_rounded),
              ),
              const SizedBox(width: 2),
            ],
            Text(
              'MAIS',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                    fontSize: 20,
                  ),
            ),
          ],
        ),
        Text(
          career.managerEmployed
              ? '${career.userClub.name} • temporada ${career.season}'
              : '${career.manager.preferredName} • sem clube • temporada ${career.season}',
          style: const TextStyle(color: AppColors.muted, fontSize: 13),
        ),
        const SizedBox(height: 10),
        SectionCard(padding: const EdgeInsets.all(14), child: Row(children: [
          Image.asset('assets/brand/tatica-manager-icon.png', width: 48, height: 48),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Tática Manager', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)), const SizedBox(height: 2), Text('Gerencie. Escala. Vence.', style: TextStyle(color: AppColors.green, fontSize: 14, fontWeight: FontWeight.w600))])),
        ])),
        const SizedBox(height: 8),
        ...items.map((item) => SectionCard(
          margin: const EdgeInsets.only(bottom: 6),
          padding: EdgeInsets.zero,
          child: ListTile(
            dense: true,
            visualDensity: VisualDensity.compact,
            minTileHeight: 68,
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
            leading: Container(width: 42, height: 42, alignment: Alignment.center, decoration: BoxDecoration(color: AppColors.green.withValues(alpha: .10), borderRadius: BorderRadius.circular(12)), child: Icon(item.icon, size: 24, color: AppColors.green)),
            title: Text(item.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            subtitle: Text(item.subtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, color: AppColors.muted)),
            trailing: const Icon(Icons.chevron_right_rounded, size: 24),
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => item.page)),
          ),
        )),
      ]),
    );
  }
}
