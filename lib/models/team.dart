import 'package:cloud_firestore/cloud_firestore.dart';

class Team {
  final String id;
  final String name;
  final List<String> members;
  final DateTime createdAt;
  final String? createdBy;
  final bool isActive;

  Team({
    required this.id,
    required this.name,
    required this.members,
    required this.createdAt,
    this.createdBy,
    this.isActive = true,
  });

  factory Team.fromFirestore(DocumentSnapshot doc, SnapshotOptions? options) {
    final data = doc.data() as Map<String, dynamic>;
    
    return Team(
      id: doc.id,
      name: data['name'] ?? '',
      members: List<String>.from(data['members'] ?? []),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      createdBy: data['createdBy'],
      isActive: data['isActive'] ?? true,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'members': members,
      'createdAt': Timestamp.fromDate(createdAt),
      'createdBy': createdBy,
      'isActive': isActive,
    };
  }

  Team copyWith({
    String? id,
    String? name,
    List<String>? members,
    DateTime? createdAt,
    String? createdBy,
    bool? isActive,
  }) {
    return Team(
      id: id ?? this.id,
      name: name ?? this.name,
      members: members ?? this.members,
      createdAt: createdAt ?? this.createdAt,
      createdBy: createdBy ?? this.createdBy,
      isActive: isActive ?? this.isActive,
    );
  }
}
