import 'package:cloud_firestore/cloud_firestore.dart';

class Hunt {
  final String id;
  final String title;
  final String description;
  final List<String> questionIds;
  final DateTime startTime;
  final DateTime endTime;
  final String createdBy;
  final DateTime createdAt;
  final bool isActive;
  final int maxTeams;
  final List<String> teamIds;

  Hunt({
    required this.id,
    required this.title,
    required this.description,
    required this.questionIds,
    required this.startTime,
    required this.endTime,
    required this.createdBy,
    required this.createdAt,
    this.isActive = true,
    this.maxTeams = 0,
    this.teamIds = const [],
  });

  factory Hunt.fromFirestore(DocumentSnapshot doc, SnapshotOptions? options) {
    final data = doc.data() as Map<String, dynamic>;
    
    return Hunt(
      id: doc.id,
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      questionIds: List<String>.from(data['questionIds'] ?? []),
      startTime: (data['startTime'] as Timestamp?)?.toDate() ?? DateTime.now(),
      endTime: (data['endTime'] as Timestamp?)?.toDate() ?? DateTime.now(),
      createdBy: data['createdBy'] ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isActive: data['isActive'] ?? true,
      maxTeams: data['maxTeams'] ?? 0,
      teamIds: List<String>.from(data['teamIds'] ?? []),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'title': title,
      'description': description,
      'questionIds': questionIds,
      'startTime': Timestamp.fromDate(startTime),
      'endTime': Timestamp.fromDate(endTime),
      'createdBy': createdBy,
      'createdAt': Timestamp.fromDate(createdAt),
      'isActive': isActive,
      'maxTeams': maxTeams,
      'teamIds': teamIds,
    };
  }

  Hunt copyWith({
    String? id,
    String? title,
    String? description,
    List<String>? questionIds,
    DateTime? startTime,
    DateTime? endTime,
    String? createdBy,
    DateTime? createdAt,
    bool? isActive,
    int? maxTeams,
    List<String>? teamIds,
  }) {
    return Hunt(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      questionIds: questionIds ?? this.questionIds,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      createdBy: createdBy ?? this.createdBy,
      createdAt: createdAt ?? this.createdAt,
      isActive: isActive ?? this.isActive,
      maxTeams: maxTeams ?? this.maxTeams,
      teamIds: teamIds ?? this.teamIds,
    );
  }
}
