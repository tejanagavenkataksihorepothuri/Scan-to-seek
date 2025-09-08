import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/constants.dart';
import '../../../services/auth_service.dart';

class ResultsPage extends StatefulWidget {
  final String huntId;
  
  const ResultsPage({super.key, required this.huntId});

  @override
  State<ResultsPage> createState() => _ResultsPageState();
}

class _ResultsPageState extends State<ResultsPage> with TickerProviderStateMixin {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AuthService _authService = AuthService();
  late TabController _tabController;
  
  String? _currentTeamId;
  Map<String, dynamic>? _huntData;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _currentTeamId = _authService.currentUser?.uid;
    _loadHuntData();
  }

  Future<void> _loadHuntData() async {    
    try {
      final huntDoc = await _firestore.collection('hunts').doc(widget.huntId).get();
      if (huntDoc.exists) {
        setState(() {
          _huntData = huntDoc.data();
          _isLoading = false;
        });
      } else {
        setState(() {
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error loading hunt data: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Results'),
          backgroundColor: const Color(AppConstants.primaryBlue),
          foregroundColor: Colors.white,
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_huntData?['title'] ?? 'Results'),
        backgroundColor: const Color(AppConstants.primaryBlue),
        foregroundColor: Colors.white,
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.person), text: 'My Results'),
            Tab(icon: Icon(Icons.leaderboard), text: 'Leaderboard'),
            Tab(icon: Icon(Icons.analytics), text: 'Analysis'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: _shareResults,
          ),
        ],
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildMyResultsTab(),
          _buildLeaderboardTab(),
          _buildAnalysisTab(),
        ],
      ),
    );
  }
  
  Widget _buildMyResultsTab() {
    return FutureBuilder<Map<String, dynamic>>(
      future: _getMyResults(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        
        final results = snapshot.data ?? {};
        final submissions = results['submissions'] as List<Map<String, dynamic>>? ?? [];
        final totalScore = results['totalScore'] as int? ?? 0;
        final maxPossibleScore = results['maxPossibleScore'] as int? ?? 1;
        final completedQuestions = submissions.length;
        final totalQuestions = results['totalQuestions'] as int? ?? 1;
        final accuracy = completedQuestions > 0 
            ? (submissions.where((s) => s['isCorrect'] == true).length / completedQuestions * 100).round()
            : 0;
        
        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Summary Card
              Card(
                elevation: 4,
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _buildScoreCircle(
                            'Score',
                            '$totalScore',
                            '/ $maxPossibleScore',
                            Colors.blue,
                          ),
                          _buildScoreCircle(
                            'Accuracy',
                            '$accuracy%',
                            '',
                            Colors.green,
                          ),
                          _buildScoreCircle(
                            'Completed',
                            '$completedQuestions',
                            '/ $totalQuestions',
                            Colors.orange,
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      LinearProgressIndicator(
                        value: maxPossibleScore > 0 ? totalScore / maxPossibleScore : 0,
                        backgroundColor: Colors.grey.shade300,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.blue.shade600),
                        minHeight: 8,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Overall Progress: ${maxPossibleScore > 0 ? ((totalScore / maxPossibleScore) * 100).round() : 0}%',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              
              const SizedBox(height: 24),
              
              // Question Results
              const Text(
                'Question Results',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              
              if (submissions.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Center(
                      child: Column(
                        children: [
                          Icon(Icons.quiz, size: 64, color: Colors.grey.shade400),
                          const SizedBox(height: 16),
                          const Text(
                            'No submissions yet',
                            style: TextStyle(fontSize: 18, color: Colors.grey),
                          ),
                          const Text(
                            'Start answering questions to see your results',
                            style: TextStyle(color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: submissions.length,
                  itemBuilder: (context, index) {
                    final submission = submissions[index];
                    return _buildSubmissionCard(submission, index + 1);
                  },
                ),
              
              const SizedBox(height: 24),
              
              // Time Analysis
              _buildTimeAnalysis(results['timeAnalysis'] as Map<String, dynamic>? ?? {}),
            ],
          ),
        );
      },
    );
  }
  
  Widget _buildLeaderboardTab() {
    return StreamBuilder<QuerySnapshot>(
      stream: _getLeaderboardStream(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.leaderboard, size: 64, color: Colors.grey),
                SizedBox(height: 16),
                Text(
                  'No teams on leaderboard yet',
                  style: TextStyle(fontSize: 18, color: Colors.grey),
                ),
              ],
            ),
          );
        }
        
        final teams = snapshot.data!.docs;
        
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: teams.length,
          itemBuilder: (context, index) {
            final teamData = teams[index].data() as Map<String, dynamic>;
            final isCurrentTeam = teams[index].id == _currentTeamId;
            
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              color: isCurrentTeam ? Colors.blue.shade50 : null,
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: _getRankColor(index + 1),
                  child: Text(
                    '${index + 1}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                title: Row(
                  children: [
                    Expanded(
                      child: Text(
                        teamData['name'] ?? 'Team ${index + 1}',
                        style: TextStyle(
                          fontWeight: isCurrentTeam ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                    ),
                    if (isCurrentTeam)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade600,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'YOU',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                  ],
                ),
                subtitle: Row(
                  children: [
                    Icon(Icons.star, size: 16, color: Colors.amber.shade600),
                    const SizedBox(width: 4),
                    Text('${teamData['score'] ?? 0} points'),
                    const SizedBox(width: 16),
                    Icon(Icons.check_circle, size: 16, color: Colors.green.shade600),
                    const SizedBox(width: 4),
                    Text('${teamData['completedQuestions'] ?? 0} questions'),
                  ],
                ),
                trailing: _buildRankChange(teamData['rankChange']),
              ),
            );
          },
        );
      },
    );
  }
  
  Widget _buildAnalysisTab() {
    return FutureBuilder<Map<String, dynamic>>(
      future: _getAnalysisData(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        
        final analysis = snapshot.data ?? {};
        
        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Performance Insights
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Performance Insights',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildInsightItem(
                        'Strongest Topic',
                        analysis['strongestTopic'] ?? 'N/A',
                        Icons.trending_up,
                        Colors.green,
                      ),
                      _buildInsightItem(
                        'Weakest Topic',
                        analysis['weakestTopic'] ?? 'N/A',
                        Icons.trending_down,
                        Colors.red,
                      ),
                      _buildInsightItem(
                        'Average Time per Question',
                        '${analysis['avgTimePerQuestion'] ?? 0}s',
                        Icons.timer,
                        Colors.blue,
                      ),
                      _buildInsightItem(
                        'Hints Used',
                        '${analysis['totalHintsUsed'] ?? 0}',
                        Icons.lightbulb,
                        Colors.orange,
                      ),
                    ],
                  ),
                ),
              ),
              
              const SizedBox(height: 16),
              
              // Question Type Analysis
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Question Type Performance',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      ...((analysis['questionTypes'] as Map<String, dynamic>?) ?? {}).entries.map(
                        (entry) => _buildQuestionTypeBar(entry.key, entry.value),
                      ),
                    ],
                  ),
                ),
              ),
              
              const SizedBox(height: 16),
              
              // Difficulty Analysis
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Difficulty Level Performance',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      ...['Easy', 'Medium', 'Hard'].map(
                        (difficulty) => _buildDifficultyBar(
                          difficulty,
                          (analysis['difficulties'] as Map<String, dynamic>?)?[difficulty.toLowerCase()] ?? 0,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              
              const SizedBox(height: 16),
              
              // Recommendations
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.psychology, color: Colors.blue.shade600),
                          const SizedBox(width: 8),
                          const Text(
                            'Recommendations',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      ...((analysis['recommendations'] as List<String>?) ?? []).map(
                        (recommendation) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(Icons.lightbulb_outline, size: 16, color: Colors.amber.shade600),
                              const SizedBox(width: 8),
                              Expanded(child: Text(recommendation)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
  
  Widget _buildScoreCircle(String label, String value, String suffix, Color color) {
    return Column(
      children: [
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color.withOpacity(0.1),
            border: Border.all(color: color, width: 3),
          ),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                if (suffix.isNotEmpty)
                  Text(
                    suffix,
                    style: TextStyle(
                      fontSize: 12,
                      color: color,
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
  
  Widget _buildSubmissionCard(Map<String, dynamic> submission, int questionNumber) {
    final isCorrect = submission['isCorrect'] ?? false;
    final score = submission['score'] ?? 0;
    final maxScore = submission['maxScore'] ?? 100;
    
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: isCorrect ? Colors.green : Colors.red,
          child: Icon(
            isCorrect ? Icons.check : Icons.close,
            color: Colors.white,
          ),
        ),
        title: Text(
          submission['questionTitle'] ?? 'Question $questionNumber',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Row(
          children: [
            Text('Score: $score / $maxScore'),
            const SizedBox(width: 16),
            Text(
              _formatTimestamp(submission['submittedAt']),
              style: const TextStyle(color: Colors.grey),
            ),
          ],
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (submission['submittedAnswer'] != null) ...[
                  const Text(
                    'Your Answer:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(submission['submittedAnswer']),
                  const SizedBox(height: 8),
                ],
                if (submission['correctAnswer'] != null && !isCorrect) ...[
                  const Text(
                    'Correct Answer:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(submission['correctAnswer']),
                  const SizedBox(height: 8),
                ],
                if (submission['feedback'] != null) ...[
                  const Text(
                    'Feedback:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(submission['feedback']),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildTimeAnalysis(Map<String, dynamic> timeData) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Time Analysis',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildTimeStatItem(
                  'Total Time',
                  '${timeData['totalTime'] ?? 0}m',
                  Icons.timer,
                  Colors.blue,
                ),
                _buildTimeStatItem(
                  'Avg/Question',
                  '${timeData['avgPerQuestion'] ?? 0}s',
                  Icons.speed,
                  Colors.green,
                ),
                _buildTimeStatItem(
                  'Fastest',
                  '${timeData['fastest'] ?? 0}s',
                  Icons.flash_on,
                  Colors.orange,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildTimeStatItem(String label, String value, IconData icon, Color color) {
    return Column(
      children: [
        Icon(icon, color: color, size: 24),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: Colors.grey,
          ),
        ),
      ],
    );
  }
  
  Widget _buildInsightItem(String label, String value, IconData icon, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildQuestionTypeBar(String type, dynamic data) {
    final correct = (data['correct'] ?? 0).toDouble();
    final total = (data['total'] ?? 1).toDouble();
    final percentage = total > 0 ? (correct / total) : 0.0;
    
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                type.replaceAll('_', ' ').toUpperCase(),
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),
              Text('${(percentage * 100).round()}%'),
            ],
          ),
          const SizedBox(height: 4),
          LinearProgressIndicator(
            value: percentage,
            backgroundColor: Colors.grey.shade300,
            valueColor: AlwaysStoppedAnimation<Color>(
              percentage >= 0.8 ? Colors.green :
              percentage >= 0.6 ? Colors.orange : Colors.red,
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildDifficultyBar(String difficulty, dynamic data) {
    final correct = (data['correct'] ?? 0).toDouble();
    final total = (data['total'] ?? 1).toDouble();
    final percentage = total > 0 ? (correct / total) : 0.0;
    
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                difficulty,
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),
              Text('${correct.toInt()}/${total.toInt()} (${(percentage * 100).round()}%)'),
            ],
          ),
          const SizedBox(height: 4),
          LinearProgressIndicator(
            value: percentage,
            backgroundColor: Colors.grey.shade300,
            valueColor: AlwaysStoppedAnimation<Color>(
              _getDifficultyColor(difficulty),
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildRankChange(dynamic rankChange) {
    if (rankChange == null || rankChange == 0) {
      return const Icon(Icons.remove, color: Colors.grey);
    }
    
    final isUp = rankChange > 0;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          isUp ? Icons.arrow_upward : Icons.arrow_downward,
          color: isUp ? Colors.green : Colors.red,
          size: 16,
        ),
        Text(
          '${rankChange.abs()}',
          style: TextStyle(
            color: isUp ? Colors.green : Colors.red,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
  
  Color _getRankColor(int rank) {
    switch (rank) {
      case 1:
        return Colors.amber;
      case 2:
        return Colors.grey;
      case 3:
        return Colors.brown;
      default:
        return Colors.blue;
    }
  }
  
  Color _getDifficultyColor(String difficulty) {
    switch (difficulty.toLowerCase()) {
      case 'easy':
        return Colors.green;
      case 'medium':
        return Colors.orange;
      case 'hard':
        return Colors.red;
      default:
        return Colors.blue;
    }
  }
  
  String _formatTimestamp(dynamic timestamp) {
    if (timestamp == null) return 'Unknown';
    
    DateTime dateTime;
    if (timestamp is Timestamp) {
      dateTime = timestamp.toDate();
    } else if (timestamp is DateTime) {
      dateTime = timestamp;
    } else {
      return 'Invalid date';
    }
    
    return '${dateTime.day}/${dateTime.month}/${dateTime.year} ${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
  }
  
  Future<Map<String, dynamic>> _getMyResults() async {
    try {
      if (_currentTeamId == null) {
        return {};
      }
      
      final submissions = await _firestore
          .collection('submissions')
          .where('teamId', isEqualTo: _currentTeamId)
          .where('huntId', isEqualTo: widget.huntId)
          .orderBy('submittedAt')
          .get();
      
      final submissionsList = submissions.docs.map((doc) => doc.data()).toList();
      final totalScore = submissionsList.fold<int>(0, (sum, sub) => sum + (sub['score'] as int? ?? 0));
      final maxPossibleScore = submissionsList.fold<int>(0, (sum, sub) => sum + (sub['maxScore'] as int? ?? 0));
      
      // Get total questions for this hunt
      final huntDoc = await _firestore.collection('hunts').doc(widget.huntId).get();
      final huntData = huntDoc.data() ?? {};
      final totalQuestions = (huntData['questions'] as List?)?.length ?? 0;
      
      return {
        'submissions': submissionsList,
        'totalScore': totalScore,
        'maxPossibleScore': maxPossibleScore,
        'totalQuestions': totalQuestions,
        'timeAnalysis': _calculateTimeAnalysis(submissionsList),
      };
    } catch (e) {
      return {};
    }
  }
  
  Future<Map<String, dynamic>> _getAnalysisData() async {
    try {
      if (_currentTeamId == null) {
        return {};
      }
      
      final submissions = await _firestore
          .collection('submissions')
          .where('teamId', isEqualTo: _currentTeamId)
          .where('huntId', isEqualTo: widget.huntId)
          .get();
      
      final submissionsList = submissions.docs.map((doc) => doc.data()).toList();
      
      return {
        'strongestTopic': 'Multiple Choice', // Would be calculated from actual data
        'weakestTopic': 'Coding', // Would be calculated from actual data
        'avgTimePerQuestion': _calculateAverageTime(submissionsList),
        'totalHintsUsed': submissionsList.fold<int>(0, (sum, sub) => sum + (sub['hintsUsed'] as int? ?? 0)),
        'questionTypes': _analyzeQuestionTypes(submissionsList),
        'difficulties': _analyzeDifficulties(submissionsList),
        'recommendations': _generateRecommendations(submissionsList),
      };
    } catch (e) {
      return {};
    }
  }
  
  Map<String, dynamic> _calculateTimeAnalysis(List<Map<String, dynamic>> submissions) {
    if (submissions.isEmpty) return {};
    
    // This would be calculated from actual submission timestamps
    return {
      'totalTime': 45, // minutes
      'avgPerQuestion': 120, // seconds
      'fastest': 30, // seconds
    };
  }
  
  int _calculateAverageTime(List<Map<String, dynamic>> submissions) {
    // Would calculate from actual timestamps
    return 120; // seconds
  }
  
  Map<String, dynamic> _analyzeQuestionTypes(List<Map<String, dynamic>> submissions) {
    // Would analyze actual question types from submissions
    return {
      'multiple_choice': {'correct': 5, 'total': 7},
      'true_false': {'correct': 3, 'total': 3},
      'coding': {'correct': 1, 'total': 3},
      'short_answer': {'correct': 4, 'total': 5},
    };
  }
  
  Map<String, dynamic> _analyzeDifficulties(List<Map<String, dynamic>> submissions) {
    // Would analyze actual difficulty levels from submissions
    return {
      'easy': {'correct': 8, 'total': 10},
      'medium': {'correct': 4, 'total': 6},
      'hard': {'correct': 1, 'total': 4},
    };
  }
  
  List<String> _generateRecommendations(List<Map<String, dynamic>> submissions) {
    // Would generate based on performance analysis
    return [
      'Focus on coding questions - your accuracy is lower here',
      'You\'re doing great with multiple choice questions!',
      'Consider spending more time on hard difficulty questions',
      'Try to use fewer hints to maximize your score',
    ];
  }
  
  Stream<QuerySnapshot> _getLeaderboardStream() {    
    return _firestore
        .collection('teams')
        .where('currentHunt', isEqualTo: widget.huntId)
        .orderBy('score', descending: true)
        .snapshots();
  }
  
  void _shareResults() {
    // Implement sharing functionality
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Share functionality would be implemented here')),
    );
  }
  
  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }
}
