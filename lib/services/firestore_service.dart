import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import '../models/treasure_hunt.dart';
import '../models/submission.dart';
import '../models/leaderboard.dart';
import '../models/question.dart';
import '../core/constants.dart';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final Uuid _uuid = const Uuid();

  // Treasure Hunt Methods
  Future<String> createTreasureHunt(TreasureHunt hunt) async {
    try {
      final docRef = await _firestore
          .collection(AppConstants.treasureHuntsCollection)
          .add(hunt.toFirestore());
      return docRef.id;
    } catch (e) {
      throw Exception('Failed to create treasure hunt: ${e.toString()}');
    }
  }

  Future<void> updateTreasureHunt(String huntId, TreasureHunt hunt) async {
    try {
      await _firestore
          .collection(AppConstants.treasureHuntsCollection)
          .doc(huntId)
          .update(hunt.toFirestore());
    } catch (e) {
      throw Exception('Failed to update treasure hunt: ${e.toString()}');
    }
  }

  Future<TreasureHunt?> getTreasureHunt(String huntId) async {
    try {
      final doc = await _firestore
          .collection(AppConstants.treasureHuntsCollection)
          .doc(huntId)
          .get();

      if (doc.exists) {
        return TreasureHunt.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      throw Exception('Failed to get treasure hunt: ${e.toString()}');
    }
  }

  Future<List<TreasureHunt>> getTreasureHuntsByEvent(String eventId) async {
    try {
      final querySnapshot = await _firestore
          .collection(AppConstants.treasureHuntsCollection)
          .where('eventId', isEqualTo: eventId)
          .orderBy('createdAt', descending: true)
          .get();

      return querySnapshot.docs
          .map((doc) => TreasureHunt.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw Exception('Failed to get treasure hunts: ${e.toString()}');
    }
  }

  Future<List<TreasureHunt>> getActiveTreasureHunts() async {
    try {
      final querySnapshot = await _firestore
          .collection(AppConstants.treasureHuntsCollection)
          .where('isActive', isEqualTo: true)
          .orderBy('createdAt', descending: true)
          .get();

      return querySnapshot.docs
          .map((doc) => TreasureHunt.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw Exception('Failed to get active treasure hunts: ${e.toString()}');
    }
  }

  Future<void> deleteTreasureHunt(String huntId) async {
    try {
      await _firestore
          .collection(AppConstants.treasureHuntsCollection)
          .doc(huntId)
          .delete();
    } catch (e) {
      throw Exception('Failed to delete treasure hunt: ${e.toString()}');
    }
  }

  // QR Code Methods
  Future<String> createQRCode({
    required String huntId,
    required String questionId,
    Map<String, dynamic>? location,
  }) async {
    try {
      final qrCode = _uuid.v4();
      final qrData = {
        'huntId': huntId,
        'questionId': questionId,
        'code': qrCode,
        'isActive': true,
        'scanCount': 0,
        'lastScannedAt': null,
        'lastScannedBy': null,
        'location': location,
      };

      await _firestore
          .collection(AppConstants.qrCodesCollection)
          .doc(qrCode)
          .set(qrData);

      return qrCode;
    } catch (e) {
      throw Exception('Failed to create QR code: ${e.toString()}');
    }
  }

  Future<Map<String, dynamic>?> getQRCodeData(String qrCode) async {
    try {
      final doc = await _firestore
          .collection(AppConstants.qrCodesCollection)
          .doc(qrCode)
          .get();

      if (doc.exists && doc.data()?['isActive'] == true) {
        // Update scan count and last scanned info
        await _firestore
            .collection(AppConstants.qrCodesCollection)
            .doc(qrCode)
            .update({
          'scanCount': FieldValue.increment(1),
          'lastScannedAt': Timestamp.now(),
        });

        return doc.data();
      }
      return null;
    } catch (e) {
      throw Exception('Failed to get QR code data: ${e.toString()}');
    }
  }

  // Submission Methods
  Future<String> createSubmission(Submission submission) async {
    try {
      final docRef = await _firestore
          .collection(AppConstants.submissionsCollection)
          .add(submission.toFirestore());
      return docRef.id;
    } catch (e) {
      throw Exception('Failed to create submission: ${e.toString()}');
    }
  }

  Future<void> updateSubmission(String submissionId, Submission submission) async {
    try {
      await _firestore
          .collection(AppConstants.submissionsCollection)
          .doc(submissionId)
          .update(submission.toFirestore());
    } catch (e) {
      throw Exception('Failed to update submission: ${e.toString()}');
    }
  }

  Future<Submission?> getSubmission(String submissionId) async {
    try {
      final doc = await _firestore
          .collection(AppConstants.submissionsCollection)
          .doc(submissionId)
          .get();

      if (doc.exists) {
        return Submission.fromFirestore(doc, null);
      }
      return null;
    } catch (e) {
      throw Exception('Failed to get submission: ${e.toString()}');
    }
  }

  Future<Submission?> getUserSubmissionForHunt(String userId, String huntId) async {
    try {
      final querySnapshot = await _firestore
          .collection(AppConstants.submissionsCollection)
          .where('userId', isEqualTo: userId)
          .where('huntId', isEqualTo: huntId)
          .limit(1)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        return Submission.fromFirestore(querySnapshot.docs.first, null);
      }
      return null;
    } catch (e) {
      throw Exception('Failed to get user submission: ${e.toString()}');
    }
  }

  Future<List<Submission>> getSubmissionsByHunt(String huntId) async {
    try {
      final querySnapshot = await _firestore
          .collection(AppConstants.submissionsCollection)
          .where('huntId', isEqualTo: huntId)
          .orderBy('totalScore', descending: true)
          .get();

      return querySnapshot.docs
          .map((doc) => Submission.fromFirestore(doc, null))
          .toList();
    } catch (e) {
      throw Exception('Failed to get submissions by hunt: ${e.toString()}');
    }
  }

  Future<void> addAnswerToSubmission({
    required String submissionId,
    required Answer answer,
  }) async {
    try {
      await _firestore
          .collection(AppConstants.submissionsCollection)
          .doc(submissionId)
          .update({
        'answers': FieldValue.arrayUnion([answer.toMap()]),
        'totalScore': FieldValue.increment(answer.pointsEarned),
        'totalTimeTaken': FieldValue.increment(answer.timeTaken),
      });
    } catch (e) {
      throw Exception('Failed to add answer to submission: ${e.toString()}');
    }
  }

  // Leaderboard Methods
  Future<void> updateLeaderboard(Leaderboard leaderboard) async {
    try {
      await _firestore
          .collection(AppConstants.leaderboardsCollection)
          .doc(leaderboard.id)
          .set(leaderboard.toFirestore(), SetOptions(merge: true));
    } catch (e) {
      throw Exception('Failed to update leaderboard: ${e.toString()}');
    }
  }

  Future<Leaderboard?> getLeaderboard({
    required String eventId,
    String? huntId,
  }) async {
    try {
      Query query = _firestore
          .collection(AppConstants.leaderboardsCollection)
          .where('eventId', isEqualTo: eventId);

      if (huntId != null) {
        query = query.where('huntId', isEqualTo: huntId);
      } else {
        query = query.where('huntId', isNull: true);
      }

      final querySnapshot = await query.limit(1).get();

      if (querySnapshot.docs.isNotEmpty) {
        return Leaderboard.fromFirestore(querySnapshot.docs.first);
      }
      return null;
    } catch (e) {
      throw Exception('Failed to get leaderboard: ${e.toString()}');
    }
  }

  Stream<Leaderboard?> getLeaderboardStream({
    required String eventId,
    String? huntId,
  }) {
    try {
      Query query = _firestore
          .collection(AppConstants.leaderboardsCollection)
          .where('eventId', isEqualTo: eventId);

      if (huntId != null) {
        query = query.where('huntId', isEqualTo: huntId);
      } else {
        query = query.where('huntId', isNull: true);
      }

      return query.limit(1).snapshots().map((snapshot) {
        if (snapshot.docs.isNotEmpty) {
          return Leaderboard.fromFirestore(snapshot.docs.first);
        }
        return null;
      });
    } catch (e) {
      throw Exception('Failed to get leaderboard stream: ${e.toString()}');
    }
  }

  // Coding Challenge Methods
  Future<String> createCodingChallenge({
    required String questionId,
    required String problemStatement,
    required String language,
    required String templateCode,
    required List<TestCase> testCases,
    required int timeLimit,
    required int memoryLimit,
  }) async {
    try {
      final challengeData = {
        'questionId': questionId,
        'problemStatement': problemStatement,
        'language': language,
        'templateCode': templateCode,
        'testCases': testCases.map((tc) => tc.toMap()).toList(),
        'timeLimit': timeLimit,
        'memoryLimit': memoryLimit,
        'createdAt': Timestamp.now(),
      };

      final docRef = await _firestore
          .collection(AppConstants.codingChallengesCollection)
          .add(challengeData);

      return docRef.id;
    } catch (e) {
      throw Exception('Failed to create coding challenge: ${e.toString()}');
    }
  }

  Future<Map<String, dynamic>?> getCodingChallenge(String challengeId) async {
    try {
      final doc = await _firestore
          .collection(AppConstants.codingChallengesCollection)
          .doc(challengeId)
          .get();

      return doc.exists ? doc.data() : null;
    } catch (e) {
      throw Exception('Failed to get coding challenge: ${e.toString()}');
    }
  }

  // Team Session Methods
  Future<String> createTeamSession({
    required String teamId,
    required String challengeId,
  }) async {
    try {
      final uniqueCode = _generateTeamCode();
      final sessionData = {
        'teamId': teamId,
        'challengeId': challengeId,
        'uniqueCode': uniqueCode,
        'currentCode': '',
        'testResults': [],
        'score': 0,
        'isCompleted': false,
        'createdAt': Timestamp.now(),
        'lastUpdated': Timestamp.now(),
      };

      final docRef = await _firestore
          .collection(AppConstants.teamSessionsCollection)
          .add(sessionData);

      return uniqueCode;
    } catch (e) {
      throw Exception('Failed to create team session: ${e.toString()}');
    }
  }

  Future<Map<String, dynamic>?> getTeamSessionByCode(String uniqueCode) async {
    try {
      final querySnapshot = await _firestore
          .collection(AppConstants.teamSessionsCollection)
          .where('uniqueCode', isEqualTo: uniqueCode)
          .limit(1)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        return querySnapshot.docs.first.data();
      }
      return null;
    } catch (e) {
      throw Exception('Failed to get team session: ${e.toString()}');
    }
  }

  Future<void> updateTeamSession({
    required String uniqueCode,
    String? currentCode,
    List<Map<String, dynamic>>? testResults,
    int? score,
    bool? isCompleted,
  }) async {
    try {
      final Map<String, dynamic> updates = {
        'lastUpdated': Timestamp.now(),
      };

      if (currentCode != null) updates['currentCode'] = currentCode;
      if (testResults != null) updates['testResults'] = testResults;
      if (score != null) updates['score'] = score;
      if (isCompleted != null) updates['isCompleted'] = isCompleted;

      final querySnapshot = await _firestore
          .collection(AppConstants.teamSessionsCollection)
          .where('uniqueCode', isEqualTo: uniqueCode)
          .limit(1)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        await querySnapshot.docs.first.reference.update(updates);
      }
    } catch (e) {
      throw Exception('Failed to update team session: ${e.toString()}');
    }
  }

  // Helper Methods
  String _generateTeamCode() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = DateTime.now().millisecondsSinceEpoch;
    String result = '';
    
    for (int i = 0; i < AppConstants.teamCodeLength; i++) {
      result += chars[(random + i) % chars.length];
    }
    
    return result;
  }

  // Batch operations
  Future<void> batchDeleteQuestions(List<String> questionIds) async {
    try {
      final batch = _firestore.batch();
      
      for (String questionId in questionIds) {
        batch.delete(_firestore
            .collection(AppConstants.qrCodesCollection)
            .doc(questionId));
      }
      
      await batch.commit();
    } catch (e) {
      throw Exception('Failed to batch delete questions: ${e.toString()}');
    }
  }
}
