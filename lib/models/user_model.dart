import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String id;
  final String email;
  final String displayName;
  final String role;
  final bool isActive;
  final DateTime createdAt;
  final DateTime? lastLoginAt;
  final UserMetadata metadata;
  final String? teamId;
  final String? phone;
  final String? organization;

  UserModel({
    required this.id,
    required this.email,
    required this.displayName,
    required this.role,
    required this.isActive,
    required this.createdAt,
    this.lastLoginAt,
    required this.metadata,
    this.teamId,
    this.phone,
    this.organization,
  });

  // Getters for compatibility
  String get name => displayName;
  String get uid => id;

  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return UserModel(
      id: doc.id,
      email: data['email'] ?? '',
      displayName: data['displayName'] ?? data['name'] ?? '',
      role: data['role'] ?? '',
      isActive: data['isActive'] ?? true,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      lastLoginAt: data['lastLoginAt'] != null
          ? (data['lastLoginAt'] as Timestamp).toDate()
          : null,
      metadata: UserMetadata.fromMap(data['metadata'] ?? {}),
      teamId: data['teamId'],
      phone: data['phone'],
      organization: data['organization'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'email': email,
      'displayName': displayName,
      'name': displayName, // For backward compatibility
      'role': role,
      'isActive': isActive,
      'createdAt': Timestamp.fromDate(createdAt),
      'lastLoginAt': lastLoginAt != null 
          ? Timestamp.fromDate(lastLoginAt!) 
          : null,
      'metadata': metadata.toMap(),
      'teamId': teamId,
      'phone': phone,
      'organization': organization,
    };
  }

  UserModel copyWith({
    String? email,
    String? displayName,
    String? role,
    bool? isActive,
    DateTime? createdAt,
    DateTime? lastLoginAt,
    UserMetadata? metadata,
    String? teamId,
    String? phone,
    String? organization,
  }) {
    return UserModel(
      id: id,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      role: role ?? this.role,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      lastLoginAt: lastLoginAt ?? this.lastLoginAt,
      metadata: metadata ?? this.metadata,
      teamId: teamId ?? this.teamId,
      phone: phone ?? this.phone,
      organization: organization ?? this.organization,
    );
  }

  bool get isAdmin => role == 'admin';
  bool get isCoordinator => role == 'coordinator';
  bool get isTeam => role == 'team';
}

class UserMetadata {
  final List<String>? teamMembers;
  final List<String>? assignedEvents;
  final String? profileImage;
  final Map<String, dynamic>? preferences;

  UserMetadata({
    this.teamMembers,
    this.assignedEvents,
    this.profileImage,
    this.preferences,
  });

  factory UserMetadata.fromMap(Map<String, dynamic> map) {
    return UserMetadata(
      teamMembers: map['teamMembers'] != null
          ? List<String>.from(map['teamMembers'])
          : null,
      assignedEvents: map['assignedEvents'] != null
          ? List<String>.from(map['assignedEvents'])
          : null,
      profileImage: map['profileImage'],
      preferences: map['preferences'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'teamMembers': teamMembers,
      'assignedEvents': assignedEvents,
      'profileImage': profileImage,
      'preferences': preferences,
    };
  }

  UserMetadata copyWith({
    List<String>? teamMembers,
    List<String>? assignedEvents,
    String? profileImage,
    Map<String, dynamic>? preferences,
  }) {
    return UserMetadata(
      teamMembers: teamMembers ?? this.teamMembers,
      assignedEvents: assignedEvents ?? this.assignedEvents,
      profileImage: profileImage ?? this.profileImage,
      preferences: preferences ?? this.preferences,
    );
  }
}
