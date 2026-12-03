class PlayerContract {
  const PlayerContract({
    required this.salary,
    required this.endSeason,
    this.signingPackage = 0,
    this.agentCommission = 0,
    this.releaseFee = 0,
    this.winBonus = 0,
  });

  final int salary;
  final int endSeason;
  // Historical amounts paid at signature, not recurring debts.
  final int signingPackage;
  final int agentCommission;
  final int releaseFee;
  final int winBonus;

  int seasonsRemaining(int currentSeason) => endSeason - currentSeason;

  Map<String, dynamic> toJson() => {
        'salary': salary,
        'endSeason': endSeason,
        'signingPackage': signingPackage,
        'agentCommission': agentCommission,
        'releaseFee': releaseFee,
        'winBonus': winBonus,
      };

  factory PlayerContract.fromJson(Map<String, dynamic> json) {
    final package = (json['signingPackage'] as int? ?? 0).clamp(0, 200000000).toInt();
    return PlayerContract(
      salary: json['salary'] as int? ?? 2000,
      endSeason: json['endSeason'] as int? ?? 2027,
      signingPackage: package,
      agentCommission: (json['agentCommission'] as int? ?? 0).clamp(0, package).toInt(),
      releaseFee: (json['releaseFee'] as int? ?? 0).clamp(0, 1000000000).toInt(),
      winBonus: (json['winBonus'] as int? ?? 0).clamp(0, 1000000).toInt(),
    );
  }

  PlayerContract copyWith({int? salary, int? endSeason}) => PlayerContract(
        salary: salary ?? this.salary,
        endSeason: endSeason ?? this.endSeason,
        signingPackage: signingPackage,
        agentCommission: agentCommission,
        releaseFee: releaseFee,
        winBonus: winBonus,
      );
}
