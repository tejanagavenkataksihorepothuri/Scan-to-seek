import 'package:cloud_firestore/cloud_firestore.dart';

class Submission {
  final String id;
  final String userId;
  final String huntId;
  final String eventId;
  final String teamId;
  final String questionId;
  final String answer;
  final int score;
  final DateTime submittedAt;
  final String submittedBy;
  final Map<String, dynamic>? location;
  final List<Answer> answers;
  final int totalScore;
  final int totalTimeTaken;
  final DateTime? completedAt;
  final String status;

  Submission({
    required this.id,
    required this.userId,
    required this.huntId,
    required this.eventId,
    required this.teamId,
    required this.questionId,
    required this.answer,
    required this.score,
    required this.submittedAt,
    required this.submittedBy,
    this.location,
    this.answers = const [],
    this.totalScore = 0,
    this.totalTimeTaken = 0,
    this.completedAt,
    this.status = 'completed',
  });

  factory Submission.fromFirestore(DocumentSnapshot doc, SnapshotOptions? options) {
    final data = doc.data() as Map<String, dynamic>;
    return Submission(
      id: doc.id,
      userId: data['userId'] ?? '',
      huntId: data['huntId'] ?? '',
      eventId: data['eventId'] ?? '',
      teamId: data['teamId'] ?? '',
      questionId: data['questionId'] ?? '',
      answer: data['answer'] ?? '',
      score: data['score'] ?? 0,
      submittedAt: (data['submittedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      submittedBy: data['submittedBy'] ?? '',
      location: data['location'],
      answers: (data['answers'] as List<dynamic>?)
              ?.map((a) => Answer.fromMap(a))
              .toList() ??
          [],
      totalScore: data['totalScore'] ?? 0,
      totalTimeTaken: data['totalTimeTaken'] ?? 0,
      completedAt: data['completedAt'] != null
          ? (data['completedAt'] as Timestamp).toDate()
          : null,
      status: data['status'] ?? 'completed',
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'huntId': huntId,
      'eventId': eventId,
      'teamId': teamId,
      'questionId': questionId,
      'answer': answer,
      'score': score,
      'submittedAt': Timestamp.fromDate(submittedAt),
      'submittedBy': submittedBy,
      'location': location,
      'answers': answers.map((a) => a.toMap()).toList(),
      'totalScore': totalScore,
      'totalTimeTaken': totalTimeTaken,
      'completedAt': completedAt != null 
          ? Timestamp.fromDate(completedAt!) 
          : null,
      'status': status,
    };
  }

  Submission copyWith({
    String? id,
    String? userId,
    String? huntId,
    String? eventId,
    String? teamId,
    String? questionId,
    String? answer,
    int? score,
    DateTime? submittedAt,
    String? submittedBy,
    Map<String, dynamic>? location,
    List<Answer>? answers,
    int? totalScore,
    int? totalTimeTaken,
    DateTime? completedAt,
    String? status,
  }) {
    return Submission(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      huntId: huntId ?? this.huntId,
      eventId: eventId ?? this.eventId,
      teamId: teamId ?? this.teamId,
      questionId: questionId ?? this.questionId,
      answer: answer ?? this.answer,
      score: score ?? this.score,
      submittedAt: submittedAt ?? this.submittedAt,
      submittedBy: submittedBy ?? this.submittedBy,
      location: location ?? this.location,
      answers: answers ?? this.answers,
      totalScore: totalScore ?? this.totalScore,
      totalTimeTaken: totalTimeTaken ?? this.totalTimeTaken,
      completedAt: completedAt ?? this.completedAt,
      status: status ?? this.status,
    );
  }

  bool get isCompleted => status == 'completed';
  bool get isInProgress => status == 'in_progress';
  bool get isAbandoned => status == 'abandoned';

  int get answeredQuestions => answers.length;
  int get correctAnswers => answers.where((a) => a.isCorrect).length;
  double get accuracy => answeredQuestions > 0 
      ? correctAnswers / answeredQuestions 
      : 0.0;

  Answer? getAnswerForQuestion(String questionId) {
    try {
      return answers.firstWhere((a) => a.questionId == questionId);
    } catch (e) {
      return null;
    }
  }
}

class Answer {
  final String questionId;
  final dynamic userAnswer;
  final bool isCorrect;
  final int pointsEarned;
  final int timeTaken;
  final DateTime submittedAt;
  final int attempts;

  Answer({
    required this.questionId,
    required this.userAnswer,
    required this.isCorrect,
    required this.pointsEarned,
    required this.timeTaken,
    required this.submittedAt,
    required this.attempts,
  });

  factory Answer.fromMap(Map<String, dynamic> map) {
    return Answer(
      questionId: map['questionId'] ?? '',
      userAnswer: map['userAnswer'],
      isCorrect: map['isCorrect'] ?? false,
      pointsEarned: map['pointsEarned'] ?? 0,
      timeTaken: map['timeTaken'] ?? 0,
      submittedAt: (map['submittedAt'] as Timestamp).toDate(),
      attempts: map['attempts'] ?? 1,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'questionId': questionId,
      'userAnswer': userAnswer,
      'isCorrect': isCorrect,
      'pointsEarned': pointsEarned,
      'timeTaken': timeTaken,
      'submittedAt': Timestamp.fromDate(submittedAt),
      'attempts': attempts,
    };
  }

  Answer copyWith({
    String? questionId,
    dynamic userAnswer,
    bool? isCorrect,
    int? pointsEarned,
    int? timeTaken,
    DateTime? submittedAt,
    int? attempts,
  }) {
    return Answer(
      questionId: questionId ?? this.questionId,
      userAnswer: userAnswer ?? this.userAnswer,
      isCorrect: isCorrect ?? this.isCorrect,
      pointsEarned: pointsEarned ?? this.pointsEarned,
      timeTaken: timeTaken ?? this.timeTaken,
      submittedAt: submittedAt ?? this.submittedAt,
      attempts: attempts ?? this.attempts,
    );
  }
}
