import 'package:cloud_firestore/cloud_firestore.dart';

enum QuestionType {
  mcq,
  text,
  location,
  coding,
  boolean,
  image,
  code,
  multipleChoice,
  textInput,
}

class Question {
  final String id;
  final QuestionType type;
  final String title;
  final String content;
  final String? description;
  final String? hint;
  final List<String>? hints; // Multiple hints
  final String? imageUrl; // Image for question
  final String? language; // Programming language for coding questions
  final List<String> options;
  final String correctAnswer;
  final int points;
  final int timeLimit;
  final String qrCode;
  final int order;
  final String difficulty;
  final String? codeTemplate;
  final List<Map<String, dynamic>> testCases;
  final Map<String, dynamic>? targetLocation;
  final String? huntId;
  final DateTime createdAt;
  final String createdBy;

  Question({
    required this.id,
    required this.type,
    required this.title,
    required this.content,
    this.description,
    this.hint,
    this.hints,
    this.imageUrl,
    this.language,
    required this.options,
    required this.correctAnswer,
    required this.points,
    required this.timeLimit,
    required this.qrCode,
    required this.order,
    required this.difficulty,
    this.codeTemplate,
    this.testCases = const [],
    this.targetLocation,
    this.huntId,
    required this.createdAt,
    required this.createdBy,
  });

  factory Question.fromFirestore(DocumentSnapshot doc, SnapshotOptions? options) {
    final data = doc.data() as Map<String, dynamic>;
    
    QuestionType getTypeFromString(String typeStr) {
      switch (typeStr) {
        case 'mcq':
        case 'multipleChoice':
          return QuestionType.mcq;
        case 'text':
        case 'textInput':
          return QuestionType.text;
        case 'location':
          return QuestionType.location;
        case 'coding':
        case 'code':
          return QuestionType.coding;
        case 'boolean':
          return QuestionType.boolean;
        case 'image':
          return QuestionType.image;
        default:
          return QuestionType.mcq;
      }
    }
    
    return Question(
      id: doc.id,
      type: getTypeFromString(data['type'] ?? 'mcq'),
      title: data['title'] ?? '',
      content: data['content'] ?? '',
      description: data['description'],
      hint: data['hint'],
      hints: data['hints'] != null ? List<String>.from(data['hints']) : null,
      imageUrl: data['imageUrl'],
      language: data['language'],
      options: List<String>.from(data['options'] ?? []),
      correctAnswer: data['correctAnswer']?.toString() ?? '',
      points: data['points'] ?? 0,
      timeLimit: data['timeLimit'] ?? 0,
      qrCode: data['qrCode'] ?? '',
      order: data['order'] ?? 0,
      difficulty: data['difficulty'] ?? 'easy',
      codeTemplate: data['codeTemplate'],
      testCases: List<Map<String, dynamic>>.from(data['testCases'] ?? []),
      targetLocation: data['targetLocation'],
      huntId: data['huntId'],
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      createdBy: data['createdBy'] ?? '',
    );
  }

  factory Question.fromMap(Map<String, dynamic> map) {
    QuestionType getTypeFromString(String typeStr) {
      switch (typeStr) {
        case 'mcq':
        case 'multipleChoice':
          return QuestionType.mcq;
        case 'text':
        case 'textInput':
          return QuestionType.text;
        case 'location':
          return QuestionType.location;
        case 'coding':
        case 'code':
          return QuestionType.coding;
        case 'boolean':
          return QuestionType.boolean;
        case 'image':
          return QuestionType.image;
        default:
          return QuestionType.mcq;
      }
    }
    
    return Question(
      id: map['id'] ?? '',
      type: getTypeFromString(map['type'] ?? 'mcq'),
      title: map['title'] ?? '',
      content: map['content'] ?? '',
      description: map['description'],
      hint: map['hint'],
      options: List<String>.from(map['options'] ?? []),
      correctAnswer: map['correctAnswer']?.toString() ?? '',
      points: map['points'] ?? 0,
      timeLimit: map['timeLimit'] ?? 0,
      qrCode: map['qrCode'] ?? '',
      order: map['order'] ?? 0,
      difficulty: map['difficulty'] ?? 'easy',
      codeTemplate: map['codeTemplate'],
      testCases: List<Map<String, dynamic>>.from(map['testCases'] ?? []),
      targetLocation: map['targetLocation'],
      huntId: map['huntId'],
      createdAt: DateTime.now(),
      createdBy: map['createdBy'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    String getStringFromType(QuestionType type) {
      switch (type) {
        case QuestionType.mcq:
        case QuestionType.multipleChoice:
          return 'mcq';
        case QuestionType.text:
        case QuestionType.textInput:
          return 'text';
        case QuestionType.location:
          return 'location';
        case QuestionType.coding:
        case QuestionType.code:
          return 'coding';
        case QuestionType.boolean:
          return 'boolean';
        case QuestionType.image:
          return 'image';
        default:
          return 'mcq';
      }
    }
    
    return {
      'id': id,
      'type': getStringFromType(type),
      'title': title,
      'content': content,
      'description': description,
      'hint': hint,
      'hints': hints,
      'imageUrl': imageUrl,
      'language': language,
      'options': options,
      'correctAnswer': correctAnswer,
      'points': points,
      'timeLimit': timeLimit,
      'qrCode': qrCode,
      'order': order,
      'difficulty': difficulty,
      'codeTemplate': codeTemplate,
      'testCases': testCases,
      'targetLocation': targetLocation,
      'huntId': huntId,
      'createdAt': Timestamp.fromDate(createdAt),
      'createdBy': createdBy,
    };
  }

  Map<String, dynamic> toFirestore() {
    return toMap();
  }

  Question copyWith({
    String? id,
    QuestionType? type,
    String? title,
    String? content,
    String? description,
    String? hint,
    List<String>? options,
    String? correctAnswer,
    int? points,
    int? timeLimit,
    String? qrCode,
    int? order,
    String? difficulty,
    String? codeTemplate,
    List<Map<String, dynamic>>? testCases,
    Map<String, dynamic>? targetLocation,
    String? huntId,
    DateTime? createdAt,
    String? createdBy,
  }) {
    return Question(
      id: id ?? this.id,
      type: type ?? this.type,
      title: title ?? this.title,
      content: content ?? this.content,
      description: description ?? this.description,
      hint: hint ?? this.hint,
      options: options ?? this.options,
      correctAnswer: correctAnswer ?? this.correctAnswer,
      points: points ?? this.points,
      timeLimit: timeLimit ?? this.timeLimit,
      qrCode: qrCode ?? this.qrCode,
      order: order ?? this.order,
      difficulty: difficulty ?? this.difficulty,
      codeTemplate: codeTemplate ?? this.codeTemplate,
      testCases: testCases ?? this.testCases,
      targetLocation: targetLocation ?? this.targetLocation,
      huntId: huntId ?? this.huntId,
      createdAt: createdAt ?? this.createdAt,
      createdBy: createdBy ?? this.createdBy,
    );
  }

  bool get isMCQ => type == QuestionType.mcq || type == QuestionType.multipleChoice;
  bool get isBoolean => type == QuestionType.boolean;
  bool get isText => type == QuestionType.text || type == QuestionType.textInput;
  bool get isImage => type == QuestionType.image;
  bool get isCode => type == QuestionType.coding || type == QuestionType.code;
  bool get isLocation => type == QuestionType.location;
}

class MCQOptions {
  final String optionA;
  final String optionB;
  final String optionC;
  final String optionD;

  MCQOptions({
    required this.optionA,
    required this.optionB,
    required this.optionC,
    required this.optionD,
  });

  factory MCQOptions.fromMap(Map<String, dynamic> map) {
    return MCQOptions(
      optionA: map['a'] ?? '',
      optionB: map['b'] ?? '',
      optionC: map['c'] ?? '',
      optionD: map['d'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'a': optionA,
      'b': optionB,
      'c': optionC,
      'd': optionD,
    };
  }

  List<String> get allOptions => [optionA, optionB, optionC, optionD];
}

class CodeOptions {
  final String language;
  final String template;
  final List<TestCase> testCases;

  CodeOptions({
    required this.language,
    required this.template,
    required this.testCases,
  });

  factory CodeOptions.fromMap(Map<String, dynamic> map) {
    return CodeOptions(
      language: map['language'] ?? '',
      template: map['template'] ?? '',
      testCases: (map['testCases'] as List<dynamic>?)
              ?.map((tc) => TestCase.fromMap(tc))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'language': language,
      'template': template,
      'testCases': testCases.map((tc) => tc.toMap()).toList(),
    };
  }
}

class TestCase {
  final String input;
  final String expectedOutput;
  final bool isHidden;
  final int points;

  TestCase({
    required this.input,
    required this.expectedOutput,
    required this.isHidden,
    required this.points,
  });

  factory TestCase.fromMap(Map<String, dynamic> map) {
    return TestCase(
      input: map['input'] ?? '',
      expectedOutput: map['expectedOutput'] ?? '',
      isHidden: map['isHidden'] ?? false,
      points: map['points'] ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'input': input,
      'expectedOutput': expectedOutput,
      'isHidden': isHidden,
      'points': points,
    };
  }
}

class LocationOptions {
  final double latitude;
  final double longitude;
  final double radius;

  LocationOptions({
    required this.latitude,
    required this.longitude,
    required this.radius,
  });

  factory LocationOptions.fromMap(Map<String, dynamic> map) {
    return LocationOptions(
      latitude: map['latitude']?.toDouble() ?? 0.0,
      longitude: map['longitude']?.toDouble() ?? 0.0,
      radius: map['radius']?.toDouble() ?? 50.0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'latitude': latitude,
      'longitude': longitude,
      'radius': radius,
    };
  }
}
