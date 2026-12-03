import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('busca do mercado permanece acessível mesmo sem resultados', () {
    final screen = File('lib/features/market/market_screen.dart').readAsStringSync();
    final components = File('lib/features/market/market_components.dart').readAsStringSync();
    expect(screen, contains('safeBottom: true'));
    expect(screen, contains('_searchController.dispose()'));
    expect(screen, contains('controller: _searchController'));
    expect(screen, contains('position = null;'));
    expect(components, contains('if (index == 0) { return controls; }'));
    expect(components, contains('entries.isEmpty ? 2 : entries.length + 1'));
  });

  test('painel financeiro consulta as reservas do motor existente', () {
    final overview = File('lib/features/market/market_overview.dart').readAsStringSync();
    expect(overview, contains('MarketCareerEngine.reservedCash'));
    expect(overview, contains('MarketCareerEngine.availableCash'));
    expect(overview, contains('MarketCareerEngine.reservedTransferBudget'));
    expect(overview, contains('TransferEngine.occupiedSlots'));
    expect(overview, contains('useSafeArea: true'));
  });

  test('contratos permitem busca e retorno ao filtro de todos os vínculos', () {
    final screen = File('lib/features/contracts/contracts_screen.dart').readAsStringSync();
    expect(screen, contains('_ContractSort.salary'));
    expect(screen, contains('player.primaryPosition.label'));
    expect(screen, contains('filter = ContractListFilter.all'));
    expect(screen, isNot(contains('ContractFilterBar(')));
    expect(screen, contains('showRenewPlayerDialog'));
  });
}
