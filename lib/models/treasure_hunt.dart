import 'package:cloud_firestore/cloud_firestore.dart';
import 'question.dart';

class TreasureHunt {
  final String id;
  final String eventId;
  final String title;
  final String description;
  final List<Question> questions;
  final int totalTimeLimit;
  final int maxScore;
  final bool isActive;
  final String createdBy;
  final DateTime createdAt;

  TreasureHunt({
    required this.id,
    required this.eventId,
    required this.title,
    required this.description,
    required this.questions,
    required this.totalTimeLimit,
    required this.maxScore,
    required this.isActive,
    required this.createdBy,
    required this.createdAt,
  });

  factory TreasureHunt.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return TreasureHunt(
      id: doc.id,
      eventId: data['eventId'] ?? '',
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      questions: (data['questions'] as List<dynamic>?)
              ?.map((q) => Question.fromMap(q))
              .toList() ??
          [],
      totalTimeLimit: data['totalTimeLimit'] ?? 0,
      maxScore: data['maxScore'] ?? 0,
      isActive: data['isActive'] ?? false,
      createdBy: data['createdBy'] ?? '',
      createdAt: (data['createdAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'eventId': eventId,
      'title': title,
      'description': description,
      'questions': questions.map((q) => q.toMap()).toList(),
      'totalTimeLimit': totalTimeLimit,
      'maxScore': maxScore,
      'isActive': isActive,
      'createdBy': createdBy,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  TreasureHunt copyWith({
    String? eventId,
    String? title,
    String? description,
    List<Question>? questions,
    int? totalTimeLimit,
    int? maxScore,
    bool? isActive,
    String? createdBy,
    DateTime? createdAt,
  }) {
    return TreasureHunt(
      id: id,
      eventId: eventId ?? this.eventId,
      title: title ?? this.title,
      description: description ?? this.description,
      questions: questions ?? this.questions,
      totalTimeLimit: totalTimeLimit ?? this.totalTimeLimit,
      maxScore: maxScore ?? this.maxScore,
      isActive: isActive ?? this.isActive,
      createdBy: createdBy ?? this.createdBy,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  int get questionCount => questions.length;
  int get totalPoints => questions.fold(0, (sum, q) => sum + q.points);
  
  Question? getQuestionByQR(String qrCode) {
    try {
      return questions.firstWhere((q) => q.qrCode == qrCode);
    } catch (e) {
      return null;
    }
  }

  List<Question> get mcqQuestions => 
      questions.where((q) => q.type == QuestionType.mcq).toList();
  
  List<Question> get codeQuestions => 
      questions.where((q) => q.type == QuestionType.coding).toList();
  
  List<Question> get locationQuestions => 
      questions.where((q) => q.type == QuestionType.location).toList();
}
