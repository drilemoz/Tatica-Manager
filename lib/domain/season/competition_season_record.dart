/// Compact immutable season outcome, keyed by permanent club IDs.
/// Also marks the atomic annual prize settlement for that competition.
class CompetitionSeasonRecord {
  const CompetitionSeasonRecord({required this.season, required this.competitionId,
    required this.rankedClubIds, required this.promotedClubIds});

  final int season;
  final String competitionId;
  final List<String> rankedClubIds;
  final List<String> promotedClubIds;
  String get championId => rankedClubIds.first;

  Map<String, dynamic> toJson() => {
    'season': season, 'competitionId': competitionId,
    'rankedClubIds': rankedClubIds, 'promotedClubIds': promotedClubIds,
  };

  factory CompetitionSeasonRecord.fromJson(Map<String, dynamic> json) =>
    CompetitionSeasonRecord(season: json['season'] as int,
      competitionId: json['competitionId'] as String,
      rankedClubIds: List<String>.from(json['rankedClubIds'] as List),
      promotedClubIds: List<String>.from(json['promotedClubIds'] as List));
}
