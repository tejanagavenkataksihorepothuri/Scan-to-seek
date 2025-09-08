import 'package:cloud_firestore/cloud_firestore.dart';

class Leaderboard {
  final String id;
  final String eventId;
  final String? huntId;
  final List<TeamRanking> rankings;
  final DateTime lastUpdated;
  final bool isLive;

  Leaderboard({
    required this.id,
    required this.eventId,
    this.huntId,
    required this.rankings,
    required this.lastUpdated,
    required this.isLive,
  });

  factory Leaderboard.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Leaderboard(
      id: doc.id,
      eventId: data['eventId'] ?? '',
      huntId: data['huntId'],
      rankings: (data['rankings'] as List<dynamic>?)
              ?.map((r) => TeamRanking.fromMap(r))
              .toList() ??
          [],
      lastUpdated: (data['lastUpdated'] as Timestamp).toDate(),
      isLive: data['isLive'] ?? false,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'eventId': eventId,
      'huntId': huntId,
      'rankings': rankings.map((r) => r.toMap()).toList(),
      'lastUpdated': Timestamp.fromDate(lastUpdated),
      'isLive': isLive,
    };
  }

  Leaderboard copyWith({
    String? eventId,
    String? huntId,
    List<TeamRanking>? rankings,
    DateTime? lastUpdated,
    bool? isLive,
  }) {
    return Leaderboard(
      id: id,
      eventId: eventId ?? this.eventId,
      huntId: huntId ?? this.huntId,
      rankings: rankings ?? this.rankings,
      lastUpdated: lastUpdated ?? this.lastUpdated,
      isLive: isLive ?? this.isLive,
    );
  }

  bool get isOverallLeaderboard => huntId == null;
  bool get isHuntSpecific => huntId != null;

  TeamRanking? getTeamRanking(String teamId) {
    try {
      return rankings.firstWhere((r) => r.teamId == teamId);
    } catch (e) {
      return null;
    }
  }

  List<TeamRanking> getTopTeams(int count) {
    return rankings.take(count).toList();
  }
}

class TeamRanking {
  final String teamId;
  final String teamName;
  final int totalScore;
  final int totalTime;
  final int completedHunts;
  final DateTime lastActivity;
  final int rank;

  TeamRanking({
    required this.teamId,
    required this.teamName,
    required this.totalScore,
    required this.totalTime,
    required this.completedHunts,
    required this.lastActivity,
    required this.rank,
  });

  factory TeamRanking.fromMap(Map<String, dynamic> map) {
    return TeamRanking(
      teamId: map['teamId'] ?? '',
      teamName: map['teamName'] ?? '',
      totalScore: map['totalScore'] ?? 0,
      totalTime: map['totalTime'] ?? 0,
      completedHunts: map['completedHunts'] ?? 0,
      lastActivity: (map['lastActivity'] as Timestamp).toDate(),
      rank: map['rank'] ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'teamId': teamId,
      'teamName': teamName,
      'totalScore': totalScore,
      'totalTime': totalTime,
      'completedHunts': completedHunts,
      'lastActivity': Timestamp.fromDate(lastActivity),
      'rank': rank,
    };
  }

  TeamRanking copyWith({
    String? teamId,
    String? teamName,
    int? totalScore,
    int? totalTime,
    int? completedHunts,
    DateTime? lastActivity,
    int? rank,
  }) {
    return TeamRanking(
      teamId: teamId ?? this.teamId,
      teamName: teamName ?? this.teamName,
      totalScore: totalScore ?? this.totalScore,
      totalTime: totalTime ?? this.totalTime,
      completedHunts: completedHunts ?? this.completedHunts,
      lastActivity: lastActivity ?? this.lastActivity,
      rank: rank ?? this.rank,
    );
  }

  double get averageTimePerHunt => 
      completedHunts > 0 ? totalTime / completedHunts : 0.0;

  double get scorePerHour => 
      totalTime > 0 ? (totalScore * 3600) / totalTime : 0.0;
}
