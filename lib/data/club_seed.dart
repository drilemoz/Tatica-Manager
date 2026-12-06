import '../domain/club/club.dart';
import '../domain/club/club_identity.dart';

part 'series_d_club_seed.dart';

class ClubSeed {
  const ClubSeed({
    required this.id,
    required this.name,
    required this.nickname,
    required this.shortName,
    required this.reputation,
    required this.money,
    required this.budget,
    required this.fanBase,
    required this.primaryColor,
    required this.secondaryColor,
    required this.stadium,
    required this.capacity,
  });

  final String id;
  final String name;
  final String nickname;
  final String shortName;
  final int reputation;
  final int money;
  final int budget;
  final double fanBase;
  final int primaryColor;
  final int secondaryColor;
  final String stadium;
  final int capacity;

  ClubIdentity get identity => ClubIdentity(
        clubId: id,
        name: name,
        nickname: nickname,
        shortName: shortName,
      );

  Club toClub() => Club(
        id: id,
        name: name,
        nickname: nickname,
        shortName: shortName,
        colors: ClubColors(primaryHex: primaryColor, secondaryHex: secondaryColor),
        homeKit: ClubKit(
          primaryHex: primaryColor,
          secondaryHex: secondaryColor,
          accentHex: secondaryColor,
          shortsHex: primaryColor,
          socksHex: secondaryColor,
        ),
        awayKit: ClubKit(
          primaryHex: secondaryColor,
          secondaryHex: primaryColor,
          accentHex: primaryColor,
          shortsHex: secondaryColor,
          socksHex: secondaryColor,
        ),
        thirdKit: ClubKit(
          primaryHex: 0xFF202020,
          secondaryHex: primaryColor,
          accentHex: secondaryColor,
          shortsHex: 0xFF202020,
          socksHex: 0xFF202020,
        ),
        reputation: reputation,
        money: money,
        transferBudget: budget,
        stadium: Stadium(name: stadium, capacity: capacity, ticketPrice: 50),
        managerName: 'Técnico CPU',
        fanBase: fanBase,
        squad: const [],
      );
}

const clubSeeds2026 = <ClubSeed>[
  ClubSeed(id: 'br-club-001', name: 'Capital Paulista FC', nickname: 'Capital', shortName: 'CPT', reputation: 87, money: 157000000, budget: 125000000, fanBase: 1.00, primaryColor: 0xFFB5121B, secondaryColor: 0xFF252525, stadium: 'Estádio da Capital', capacity: 78838),
  ClubSeed(id: 'br-club-002', name: 'Rio Imperial EC', nickname: 'Imperial', shortName: 'IMP', reputation: 86, money: 146000000, budget: 116000000, fanBase: .92, primaryColor: 0xFF124E78, secondaryColor: 0xFFF4C95D, stadium: 'Arena Imperial', capacity: 43713),
  ClubSeed(id: 'br-club-003', name: 'Vale Bandeirante AC', nickname: 'Bandeirante', shortName: 'VBA', reputation: 84, money: 126000000, budget: 100000000, fanBase: .82, primaryColor: 0xFF244AA5, secondaryColor: 0xFFFFFFFF, stadium: 'Arena Vale Dourado', capacity: 61846),
  ClubSeed(id: 'br-club-004', name: 'União Carioca FC', nickname: 'União Carioca', shortName: 'UCR', reputation: 79, money: 73000000, budget: 58000000, fanBase: .50, primaryColor: 0xFFF5D323, secondaryColor: 0xFF1D7B3E, stadium: 'Estádio da União', capacity: 15000),
  ClubSeed(id: 'br-club-005', name: 'Mantiqueira Atlético', nickname: 'Mantiqueira', shortName: 'MNT', reputation: 82, money: 104000000, budget: 83000000, fanBase: .72, primaryColor: 0xFF7A1538, secondaryColor: 0xFF0B6B4F, stadium: 'Arena da Serra', capacity: 78838),
  ClubSeed(id: 'br-club-006', name: 'Porto Dourado EC', nickname: 'Dourado', shortName: 'PDO', reputation: 81, money: 94000000, budget: 75000000, fanBase: .70, primaryColor: 0xFF1451A3, secondaryColor: 0xFFE6B325, stadium: 'Estádio Porto Dourado', capacity: 47907),
  ClubSeed(id: 'br-club-007', name: 'Estrela Mineira FC', nickname: 'Estrela Mineira', shortName: 'EMI', reputation: 83, money: 115000000, budget: 92000000, fanBase: .78, primaryColor: 0xFF2C2C2C, secondaryColor: 0xFFE9E9E9, stadium: 'Arena das Minas', capacity: 46831),
  ClubSeed(id: 'br-club-008', name: 'Nacional do Cerrado', nickname: 'Cerrado', shortName: 'NCR', reputation: 82, money: 104000000, budget: 83000000, fanBase: .88, primaryColor: 0xFFF2F2F2, secondaryColor: 0xFFD64545, stadium: 'Estádio Central do Cerrado', capacity: 72000),
  ClubSeed(id: 'br-club-009', name: 'Guanabara Real FC', nickname: 'Guanabara', shortName: 'GNR', reputation: 79, money: 73000000, budget: 58000000, fanBase: .55, primaryColor: 0xFFF0F0F0, secondaryColor: 0xFFE35D6A, stadium: 'Arena Guanabara', capacity: 17000),
  ClubSeed(id: 'br-club-010', name: 'Aurora Paulista EC', nickname: 'Aurora', shortName: 'AUR', reputation: 81, money: 94000000, budget: 75000000, fanBase: .95, primaryColor: 0xFF353535, secondaryColor: 0xFFEAEAEA, stadium: 'Estádio Aurora', capacity: 47605),
  ClubSeed(id: 'br-club-011', name: 'Esportivo Sulano', nickname: 'Sulano', shortName: 'ESU', reputation: 80, money: 84000000, budget: 67000000, fanBase: .82, primaryColor: 0xFF21A4DF, secondaryColor: 0xFF23313F, stadium: 'Arena Sulana', capacity: 55000),
  ClubSeed(id: 'br-club-012', name: 'Metropolitano Cearense FC', nickname: 'Metrô Cearense', shortName: 'MCE', reputation: 79, money: 73000000, budget: 58000000, fanBase: .78, primaryColor: 0xFF202020, secondaryColor: 0xFFE6E6E6, stadium: 'Estádio Metropolitano', capacity: 21880),
  ClubSeed(id: 'br-club-013', name: 'Recife União FC', nickname: 'União Recife', shortName: 'RUF', reputation: 83, money: 115000000, budget: 92000000, fanBase: .85, primaryColor: 0xFF282828, secondaryColor: 0xFFF0C85A, stadium: 'Arena do Recife', capacity: 46000),
  ClubSeed(id: 'br-club-014', name: 'Salvador Imperial FC', nickname: 'Imperial Baiano', shortName: 'SIF', reputation: 79, money: 73000000, budget: 58000000, fanBase: .76, primaryColor: 0xFFF7F7F7, secondaryColor: 0xFF2C426B, stadium: 'Estádio da Baía', capacity: 16068),
  ClubSeed(id: 'br-club-015', name: 'Clube do Planalto', nickname: 'Planalto', shortName: 'PLA', reputation: 76, money: 42000000, budget: 33000000, fanBase: .62, primaryColor: 0xFFC74C4C, secondaryColor: 0xFF303030, stadium: 'Arena Planalto', capacity: 30000),
  ClubSeed(id: 'br-club-016', name: 'Serra Gaúcha EC', nickname: 'Serra Gaúcha', shortName: 'SGA', reputation: 81, money: 94000000, budget: 75000000, fanBase: .80, primaryColor: 0xFFC94A56, secondaryColor: 0xFFF4F4F4, stadium: 'Estádio das Serras', capacity: 50128),
  ClubSeed(id: 'br-club-017', name: 'Curitiba Central FC', nickname: 'Central', shortName: 'CTC', reputation: 74, money: 31000000, budget: 24000000, fanBase: .60, primaryColor: 0xFF277A50, secondaryColor: 0xFFEFEFEF, stadium: 'Arena Central', capacity: 32000),
  ClubSeed(id: 'br-club-018', name: 'Litoral Santista AC', nickname: 'Litoral', shortName: 'LSA', reputation: 80, money: 84000000, budget: 67000000, fanBase: .68, primaryColor: 0xFFD75A4A, secondaryColor: 0xFF252525, stadium: 'Estádio do Litoral', capacity: 32000),
  ClubSeed(id: 'br-club-019', name: 'Atlético Nordeste FC', nickname: 'Nordeste', shortName: 'ANE', reputation: 73, money: 25000000, budget: 19000000, fanBase: .52, primaryColor: 0xFF2C8A5E, secondaryColor: 0xFFF1F1F1, stadium: 'Arena Nordeste', capacity: 22600),
  ClubSeed(id: 'br-club-020', name: 'União das Araucárias', nickname: 'Araucárias', shortName: 'UAR', reputation: 72, money: 22000000, budget: 17000000, fanBase: .60, primaryColor: 0xFF314A78, secondaryColor: 0xFFF2F2F2, stadium: 'Estádio das Araucárias', capacity: 17000),
];

/// Dados iniciais da segunda divisão; valores e identidades padrão fictícios.
const seriesBClubSeeds2026 = <ClubSeed>[
  ClubSeed(id: 'br-club-021', name: 'Belo Horizonte União', nickname: 'União Mineira', shortName: 'BHU', reputation: 68, money: 9000000, budget: 3000000, fanBase: 0.41, primaryColor: 0xFF147D4A, secondaryColor: 0xFFF4F4F4, stadium: 'Arena União Mineira', capacity: 16000),
  ClubSeed(id: 'br-club-022', name: 'São João Atlético', nickname: 'São João', shortName: 'SJA', reputation: 64, money: 5000000, budget: 1666666, fanBase: 0.28, primaryColor: 0xFF303030, secondaryColor: 0xFFF4F4F4, stadium: 'Arena São João', capacity: 6500),
  ClubSeed(id: 'br-club-023', name: 'Goiânia Rubro EC', nickname: 'Rubro Goiano', shortName: 'GRU', reputation: 72, money: 13000000, budget: 4333333, fanBase: 0.54, primaryColor: 0xFFB52232, secondaryColor: 0xFFF4F4F4, stadium: 'Arena Rubro Goiano', capacity: 12500),
  ClubSeed(id: 'br-club-024', name: 'Ilha Azul FC', nickname: 'Ilha Azul', shortName: 'IAZ', reputation: 69, money: 10000000, budget: 3333333, fanBase: 0.45, primaryColor: 0xFF245DB4, secondaryColor: 0xFFF4F4F4, stadium: 'Arena Ilha Azul', capacity: 17500),
  ClubSeed(id: 'br-club-025', name: 'Ribeirão União EC', nickname: 'Ribeirão', shortName: 'RBE', reputation: 65, money: 6000000, budget: 2000000, fanBase: 0.31, primaryColor: 0xFFAA2437, secondaryColor: 0xFFF4F4F4, stadium: 'Arena Ribeirão', capacity: 15000),
  ClubSeed(id: 'br-club-026', name: 'Fortaleza Alvinegro', nickname: 'Alvinegro', shortName: 'FAL', reputation: 74, money: 15000000, budget: 5000000, fanBase: 0.61, primaryColor: 0xFF242424, secondaryColor: 0xFFF4F4F4, stadium: 'Arena Alvinegro', capacity: 36000),
  ClubSeed(id: 'br-club-027', name: 'Maceió União FC', nickname: 'União Alagoana', shortName: 'MAU', reputation: 67, money: 8000000, budget: 2666666, fanBase: 0.38, primaryColor: 0xFFCC343A, secondaryColor: 0xFFF4F4F4, stadium: 'Arena União Alagoana', capacity: 17000),
  ClubSeed(id: 'br-club-028', name: 'Carvoeiro EC', nickname: 'Carvoeiro', shortName: 'CAR', reputation: 71, money: 12000000, budget: 4000000, fanBase: 0.51, primaryColor: 0xFFE4BB30, secondaryColor: 0xFFF4F4F4, stadium: 'Arena Carvoeiro', capacity: 19000),
  ClubSeed(id: 'br-club-029', name: 'Cerrado Dourado FC', nickname: 'Dourado Central', shortName: 'CDF', reputation: 72, money: 13000000, budget: 4333333, fanBase: 0.54, primaryColor: 0xFF206C44, secondaryColor: 0xFFF4F4F4, stadium: 'Arena Dourado Central', capacity: 27000),
  ClubSeed(id: 'br-club-030', name: 'Atlético do Litoral CE', nickname: 'Litoral Cearense', shortName: 'ALC', reputation: 76, money: 17000000, budget: 5666666, fanBase: 0.68, primaryColor: 0xFF275DA8, secondaryColor: 0xFFF4F4F4, stadium: 'Arena Litoral Cearense', capacity: 40000),
  ClubSeed(id: 'br-club-031', name: 'Verde Goiano FC', nickname: 'Verde Goiano', shortName: 'VGO', reputation: 73, money: 14000000, budget: 4666666, fanBase: 0.58, primaryColor: 0xFF257C45, secondaryColor: 0xFFF4F4F4, stadium: 'Arena Verde Goiano', capacity: 14500),
  ClubSeed(id: 'br-club-032', name: 'Esportivo da Serra FC', nickname: 'Serra Verde', shortName: 'JSV', reputation: 71, money: 12000000, budget: 4000000, fanBase: 0.51, primaryColor: 0xFF36804C, secondaryColor: 0xFFF4F4F4, stadium: 'Arena Serra Verde', capacity: 18000),
  ClubSeed(id: 'br-club-033', name: 'Norte Paranaense EC', nickname: 'Norte', shortName: 'NPA', reputation: 64, money: 5000000, budget: 1666666, fanBase: 0.28, primaryColor: 0xFF4296CA, secondaryColor: 0xFFF4F4F4, stadium: 'Arena Norte', capacity: 17000),
  ClubSeed(id: 'br-club-034', name: 'Recife Mar Azul', nickname: 'União do Capibaribe', shortName: 'RNU', reputation: 68, money: 9000000, budget: 3000000, fanBase: 0.41, primaryColor: 0xFFBD3341, secondaryColor: 0xFFF4F4F4, stadium: 'Arena União do Capibaribe', capacity: 18000),
  ClubSeed(id: 'br-club-035', name: 'Novo Vale FC', nickname: 'Novo Vale', shortName: 'NVF', reputation: 70, money: 11000000, budget: 3666666, fanBase: 0.48, primaryColor: 0xFFE1B52A, secondaryColor: 0xFFF4F4F4, stadium: 'Arena Novo Vale', capacity: 12000),
  ClubSeed(id: 'br-club-036', name: 'Ferroviário dos Campos', nickname: 'Ferroviário', shortName: 'FDC', reputation: 67, money: 8000000, budget: 2666666, fanBase: 0.38, primaryColor: 0xFF333333, secondaryColor: 0xFFF4F4F4, stadium: 'Arena Ferroviário', capacity: 11000),
  ClubSeed(id: 'br-club-037', name: 'Campinas Alvinegro', nickname: 'Alvinegro Campinas', shortName: 'CAL', reputation: 68, money: 9000000, budget: 3000000, fanBase: 0.41, primaryColor: 0xFF252525, secondaryColor: 0xFFF4F4F4, stadium: 'Arena Alvinegro Campinas', capacity: 18000),
  ClubSeed(id: 'br-club-038', name: 'ABC Paulista EC', nickname: 'ABC Paulista', shortName: 'ABC', reputation: 65, money: 6000000, budget: 2000000, fanBase: 0.31, primaryColor: 0xFFE1B339, secondaryColor: 0xFFF4F4F4, stadium: 'Arena ABC Paulista', capacity: 10000),
  ClubSeed(id: 'br-club-039', name: 'Recife Rubro FC', nickname: 'Rubro Recife', shortName: 'RRF', reputation: 74, money: 15000000, budget: 5000000, fanBase: 0.61, primaryColor: 0xFFB52D38, secondaryColor: 0xFFF4F4F4, stadium: 'Arena Rubro Recife', capacity: 26000),
  ClubSeed(id: 'br-club-040', name: 'Vila do Cerrado EC', nickname: 'Vila Cerrado', shortName: 'VCE', reputation: 70, money: 11000000, budget: 3666666, fanBase: 0.48, primaryColor: 0xFFBC3942, secondaryColor: 0xFFF4F4F4, stadium: 'Arena Vila Cerrado', capacity: 11500),
];

const seriesCClubSeeds2026 = <ClubSeed>[
  ClubSeed(id: 'br-club-041', name: 'Trilhos do Interior FC', nickname: 'Trilhos', shortName: 'TC41', reputation: 66, money: 4450000, budget: 890000, fanBase: 0.41, primaryColor: 0xFF873640, secondaryColor: 0xFFF4F4F4, stadium: 'Estádio Trilhos', capacity: 14000),
  ClubSeed(id: 'br-club-042', name: 'Rio das Florestas EC', nickname: 'Florestas', shortName: 'TC42', reputation: 65, money: 4100000, budget: 820000, fanBase: 0.38, primaryColor: 0xFF206C49, secondaryColor: 0xFFF4F4F4, stadium: 'Estádio Florestas', capacity: 12000),
  ClubSeed(id: 'br-club-043', name: 'Vale Siderúrgico FC', nickname: 'Siderúrgico', shortName: 'TC43', reputation: 64, money: 3750000, budget: 750000, fanBase: 0.35, primaryColor: 0xFFB9A132, secondaryColor: 0xFFF4F4F4, stadium: 'Estádio Siderúrgico', capacity: 11000),
  ClubSeed(id: 'br-club-044', name: 'Baía do Norte AC', nickname: 'Baía do Norte', shortName: 'TC44', reputation: 68, money: 5150000, budget: 1030000, fanBase: 0.46, primaryColor: 0xFF2377A1, secondaryColor: 0xFFF4F4F4, stadium: 'Estádio Baía do Norte', capacity: 24000),
  ClubSeed(id: 'br-club-045', name: 'Serra dos Vinhedos FC', nickname: 'Vinhedos', shortName: 'TC45', reputation: 64, money: 3750000, budget: 750000, fanBase: 0.35, primaryColor: 0xFF6C2642, secondaryColor: 0xFFF4F4F4, stadium: 'Estádio Vinhedos', capacity: 15000),
  ClubSeed(id: 'br-club-046', name: 'Vale dos Tecelões EC', nickname: 'Tecelões', shortName: 'TC46', reputation: 63, money: 3400000, budget: 680000, fanBase: 0.33, primaryColor: 0xFFCB9D37, secondaryColor: 0xFFF4F4F4, stadium: 'Estádio Tecelões', capacity: 9000),
  ClubSeed(id: 'br-club-047', name: 'Bosque Campineiro FC', nickname: 'Bosque', shortName: 'TC47', reputation: 66, money: 4450000, budget: 890000, fanBase: 0.41, primaryColor: 0xFF216B43, secondaryColor: 0xFFF4F4F4, stadium: 'Estádio Bosque', capacity: 18000),
  ClubSeed(id: 'br-club-048', name: 'Verdes do Litoral EC', nickname: 'Verdes', shortName: 'TC48', reputation: 60, money: 2350000, budget: 470000, fanBase: 0.26, primaryColor: 0xFF3A814E, secondaryColor: 0xFFF4F4F4, stadium: 'Estádio Verdes', capacity: 5000),
  ClubSeed(id: 'br-club-049', name: 'União do Cotinguiba', nickname: 'Cotinguiba', shortName: 'TC49', reputation: 63, money: 3400000, budget: 680000, fanBase: 0.33, primaryColor: 0xFF26589E, secondaryColor: 0xFFF4F4F4, stadium: 'Estádio Cotinguiba', capacity: 12000),
  ClubSeed(id: 'br-club-050', name: 'Campos do Alto Uruguai', nickname: 'Alto Uruguai', shortName: 'TC50', reputation: 63, money: 3400000, budget: 680000, fanBase: 0.33, primaryColor: 0xFF41814E, secondaryColor: 0xFFF4F4F4, stadium: 'Estádio Alto Uruguai', capacity: 10000),
  ClubSeed(id: 'br-club-051', name: 'Jardim do Norte FC', nickname: 'Jardim', shortName: 'TC51', reputation: 65, money: 4100000, budget: 820000, fanBase: 0.38, primaryColor: 0xFF333333, secondaryColor: 0xFFF4F4F4, stadium: 'Estádio Jardim', capacity: 13000),
  ClubSeed(id: 'br-club-052', name: 'Colinas Paulistas AC', nickname: 'Colinas', shortName: 'TC52', reputation: 64, money: 3750000, budget: 750000, fanBase: 0.35, primaryColor: 0xFFB32F3D, secondaryColor: 0xFFF4F4F4, stadium: 'Estádio Colinas', capacity: 10000),
  ClubSeed(id: 'br-club-053', name: 'Porto das Falésias FC', nickname: 'Falésias', shortName: 'TC53', reputation: 65, money: 4100000, budget: 820000, fanBase: 0.38, primaryColor: 0xFF272727, secondaryColor: 0xFFF4F4F4, stadium: 'Estádio Falésias', capacity: 16000),
  ClubSeed(id: 'br-club-054', name: 'Ilha das Pontes EC', nickname: 'Ilha', shortName: 'TC54', reputation: 65, money: 4100000, budget: 820000, fanBase: 0.38, primaryColor: 0xFF313131, secondaryColor: 0xFFF4F4F4, stadium: 'Estádio Ilha', capacity: 19000),
  ClubSeed(id: 'br-club-055', name: 'Planalto Central AC', nickname: 'Planalto', shortName: 'TC55', reputation: 60, money: 2350000, budget: 470000, fanBase: 0.26, primaryColor: 0xFFAA3636, secondaryColor: 0xFFF4F4F4, stadium: 'Estádio Planalto', capacity: 8000),
  ClubSeed(id: 'br-club-056', name: 'Serras Sergipanas FC', nickname: 'Serras', shortName: 'TC56', reputation: 60, money: 2350000, budget: 470000, fanBase: 0.26, primaryColor: 0xFF287CB1, secondaryColor: 0xFFF4F4F4, stadium: 'Estádio Serras', capacity: 7000),
  ClubSeed(id: 'br-club-057', name: 'Costa das Enseadas EC', nickname: 'Enseadas', shortName: 'TC57', reputation: 61, money: 2700000, budget: 540000, fanBase: 0.28, primaryColor: 0xFF1B659A, secondaryColor: 0xFFF4F4F4, stadium: 'Estádio Enseadas', capacity: 6500),
  ClubSeed(id: 'br-club-058', name: 'Arruda do Sol FC', nickname: 'Arruda do Sol', shortName: 'TC58', reputation: 67, money: 4800000, budget: 960000, fanBase: 0.43, primaryColor: 0xFFB32939, secondaryColor: 0xFFF4F4F4, stadium: 'Estádio Arruda do Sol', capacity: 26000),
  ClubSeed(id: 'br-club-059', name: 'Laranjais do Interior', nickname: 'Laranjais', shortName: 'TC59', reputation: 61, money: 2700000, budget: 540000, fanBase: 0.28, primaryColor: 0xFF272727, secondaryColor: 0xFFF4F4F4, stadium: 'Estádio Laranjais', capacity: 12000),
  ClubSeed(id: 'br-club-060', name: 'Ilha dos Azulejos AC', nickname: 'Azulejos', shortName: 'TC60', reputation: 59, money: 2000000, budget: 400000, fanBase: 0.23, primaryColor: 0xFF285B9B, secondaryColor: 0xFFF4F4F4, stadium: 'Estádio Azulejos', capacity: 9000),
];

const clubSeeds = <ClubSeed>[...clubSeeds2026, ...seriesBClubSeeds2026, ...seriesCClubSeeds2026, ...seriesDClubSeeds2026];
