import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../models/leaderboard.dart';
import '../../../models/submission.dart';
import '../../../services/auth_service.dart';

class LeaderboardPage extends StatefulWidget {
  final String? eventId;
  final String? huntId;

  const LeaderboardPage({super.key, this.eventId, this.huntId});

  @override
  State<LeaderboardPage> createState() => _LeaderboardPageState();
}

class _LeaderboardPageState extends State<LeaderboardPage> with TickerProviderStateMixin {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AuthService _authService = AuthService();
  
  late TabController _tabController;
  String? currentTeamId;
  
  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadCurrentTeam();
  }
  
  Future<void> _loadCurrentTeam() async {
    final currentUser = await _authService.getUserData(_authService.currentUserId!);
    setState(() {
      currentTeamId = currentUser?.teamId;
    });
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.huntId != null ? 'Hunt Leaderboard' : 'Global Leaderboard'),
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Colors.white,
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: Colors.white,
          tabs: const [
            Tab(text: 'Rankings', icon: Icon(Icons.emoji_events)),
            Tab(text: 'Recent', icon: Icon(Icons.schedule)),
            Tab(text: 'My Team', icon: Icon(Icons.group)),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildRankingsTab(),
          _buildRecentActivity(),
          _buildMyTeamStats(),
        ],
      ),
    );
  }
  
  Widget _buildRankingsTab() {
    return StreamBuilder<QuerySnapshot>(
      stream: _getSubmissionsStream(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.emoji_events, size: 64, color: Colors.grey),
                SizedBox(height: 16),
                Text(
                  'No rankings yet',
                  style: TextStyle(fontSize: 18, color: Colors.grey),
                ),
                Text(
                  'Complete some questions to see rankings!',
                  style: TextStyle(fontSize: 14, color: Colors.grey),
                ),
              ],
            ),
          );
        }
        
        // Group submissions by team and calculate total scores
        final Map<String, TeamScore> teamScores = {};
        
        for (var doc in snapshot.data!.docs) {
          final submission = Submission.fromFirestore(doc, null);
          final teamId = submission.teamId;
          
          if (teamScores.containsKey(teamId)) {
            teamScores[teamId]!.totalScore += submission.score;
            teamScores[teamId]!.submissionCount += 1;
            if (submission.score > 0) {
              teamScores[teamId]!.correctCount += 1;
            }
          } else {
            teamScores[teamId] = TeamScore(
              teamId: teamId,
              totalScore: submission.score,
              submissionCount: 1,
              correctCount: submission.score > 0 ? 1 : 0,
            );
          }
        }
        
        // Sort teams by score, then by correct answers, then by submission count
        final sortedTeams = teamScores.values.toList()
          ..sort((a, b) {
            if (a.totalScore != b.totalScore) {
              return b.totalScore.compareTo(a.totalScore);
            }
            if (a.correctCount != b.correctCount) {
              return b.correctCount.compareTo(a.correctCount);
            }
            return a.submissionCount.compareTo(b.submissionCount);
          });
        
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: sortedTeams.length,
          itemBuilder: (context, index) {
            final teamScore = sortedTeams[index];
            final rank = index + 1;
            final isCurrentTeam = teamScore.teamId == currentTeamId;
            
            return FutureBuilder<DocumentSnapshot>(
              future: _firestore.collection('teams').doc(teamScore.teamId).get(),
              builder: (context, teamSnapshot) {
                if (!teamSnapshot.hasData) {
                  return const Card(child: ListTile(title: Text('Loading...')));
                }
                
                final teamData = teamSnapshot.data!.data() as Map<String, dynamic>?;
                final teamName = teamData?['name'] ?? 'Unknown Team';
                final memberCount = (teamData?['members'] as List?)?.length ?? 0;
                
                return Card(
                  elevation: isCurrentTeam ? 4 : 1,
                  margin: const EdgeInsets.only(bottom: 8),
                  color: isCurrentTeam ? Colors.blue.withOpacity(0.1) : null,
                  child: ListTile(
                    leading: Container(
                      width: 45,
                      height: 45,
                      decoration: BoxDecoration(
                        color: _getRankColor(rank),
                        shape: BoxShape.circle,
                        border: isCurrentTeam 
                            ? Border.all(color: Colors.blue, width: 2)
                            : null,
                      ),
                      child: Center(
                        child: rank <= 3
                            ? Icon(
                                _getRankIcon(rank),
                                color: Colors.white,
                                size: 22,
                              )
                            : Text(
                                rank.toString(),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                      ),
                    ),
                    title: Row(
                      children: [
                        Expanded(
                          child: Text(
                            teamName,
                            style: TextStyle(
                              fontWeight: isCurrentTeam ? FontWeight.bold : FontWeight.w500,
                              color: isCurrentTeam ? Colors.blue : null,
                            ),
                          ),
                        ),
                        if (isCurrentTeam)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.blue,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Text(
                              'YOU',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                      ],
                    ),
                    subtitle: Text(
                      '$memberCount members • ${teamScore.correctCount}/${teamScore.submissionCount} correct',
                    ),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '${teamScore.totalScore}',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.green,
                          ),
                        ),
                        const Text(
                          'points',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                    onTap: () => _showTeamDetails(teamScore.teamId, teamName),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
  
  Widget _buildRecentActivity() {
    return StreamBuilder<QuerySnapshot>(
      stream: _getRecentSubmissionsStream(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.history, size: 64, color: Colors.grey),
                SizedBox(height: 16),
                Text(
                  'No recent activity',
                  style: TextStyle(fontSize: 18, color: Colors.grey),
                ),
              ],
            ),
          );
        }
        
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: snapshot.data!.docs.length,
          itemBuilder: (context, index) {
            final doc = snapshot.data!.docs[index];
            final submission = Submission.fromFirestore(doc, null);
            
            return FutureBuilder<List<DocumentSnapshot>>(
              future: Future.wait([
                _firestore.collection('teams').doc(submission.teamId).get(),
                _firestore.collection('questions').doc(submission.questionId).get(),
              ]),
              builder: (context, snapshots) {
                if (!snapshots.hasData) {
                  return const Card(child: ListTile(title: Text('Loading...')));
                }
                
                final teamData = snapshots.data![0].data() as Map<String, dynamic>?;
                final questionData = snapshots.data![1].data() as Map<String, dynamic>?;
                
                final teamName = teamData?['name'] ?? 'Unknown Team';
                final questionTitle = questionData?['title'] ?? 'Unknown Question';
                final isCurrentTeam = submission.teamId == currentTeamId;
                
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  color: isCurrentTeam ? Colors.blue.withOpacity(0.05) : null,
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: submission.score > 0 
                          ? Colors.green 
                          : Colors.red.shade400,
                      child: Icon(
                        submission.score > 0 ? Icons.check : Icons.close,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                    title: Row(
                      children: [
                        Expanded(child: Text(teamName)),
                        if (isCurrentTeam)
                          const Icon(Icons.person, size: 16, color: Colors.blue),
                      ],
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Answered: $questionTitle'),
                        Text(
                          _formatTimestamp(submission.submittedAt),
                          style: const TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: submission.score > 0 
                            ? Colors.green.withOpacity(0.1)
                            : Colors.red.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '+${submission.score}',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: submission.score > 0 ? Colors.green : Colors.red,
                        ),
                      ),
                    ),
                    isThreeLine: true,
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
  
  Widget _buildMyTeamStats() {
    if (currentTeamId == null) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.group_off, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              'No Team Assigned',
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
            Text(
              'Join a team to see your stats!',
              style: TextStyle(fontSize: 14, color: Colors.grey),
            ),
          ],
        ),
      );
    }
    
    return StreamBuilder<QuerySnapshot>(
      stream: _getTeamSubmissionsStream(currentTeamId!),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        
        final submissions = snapshot.data?.docs ?? [];
        int totalScore = 0;
        int correctAnswers = 0;
        
        for (var doc in submissions) {
          final submission = Submission.fromFirestore(doc, null);
          totalScore += submission.score;
          if (submission.score > 0) correctAnswers++;
        }
        
        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // Team Info Card
              FutureBuilder<DocumentSnapshot>(
                future: _firestore.collection('teams').doc(currentTeamId).get(),
                builder: (context, teamSnapshot) {
                  if (!teamSnapshot.hasData) {
                    return const Card(child: ListTile(title: Text('Loading...')));
                  }
                  
                  final teamData = teamSnapshot.data!.data() as Map<String, dynamic>?;
                  final teamName = teamData?['name'] ?? 'Unknown Team';
                  final members = teamData?['members'] as List? ?? [];
                  
                  return Card(
                    elevation: 3,
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          CircleAvatar(
                            radius: 35,
                            backgroundColor: Theme.of(context).colorScheme.primary,
                            child: Text(
                              teamName.isNotEmpty ? teamName[0].toUpperCase() : 'T',
                              style: const TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            teamName,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${members.length} members',
                            style: const TextStyle(
                              fontSize: 14,
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              
              const SizedBox(height: 20),
              
              // Stats Cards
              Row(
                children: [
                  Expanded(
                    child: _buildStatCard('Total Score', totalScore.toString(), Icons.stars, Colors.orange),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildStatCard('Submissions', submissions.length.toString(), Icons.quiz, Colors.blue),
                  ),
                ],
              ),
              
              const SizedBox(height: 12),
              
              Row(
                children: [
                  Expanded(
                    child: _buildStatCard('Correct', correctAnswers.toString(), Icons.check_circle, Colors.green),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildStatCard('Accuracy', 
                        submissions.isNotEmpty ? '${((correctAnswers / submissions.length) * 100).round()}%' : '0%', 
                        Icons.trending_up, Colors.purple),
                  ),
                ],
              ),
              
              const SizedBox(height: 24),
              
              // Recent Submissions
              if (submissions.isNotEmpty) ...[
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Recent Submissions',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: submissions.length > 10 ? 10 : submissions.length,
                  itemBuilder: (context, index) {
                    final doc = submissions[index];
                    final submission = Submission.fromFirestore(doc, null);
                    
                    return FutureBuilder<DocumentSnapshot>(
                      future: _firestore.collection('questions').doc(submission.questionId).get(),
                      builder: (context, questionSnapshot) {
                        if (!questionSnapshot.hasData) {
                          return const Card(child: ListTile(title: Text('Loading...')));
                        }
                        
                        final questionData = questionSnapshot.data!.data() as Map<String, dynamic>?;
                        final questionTitle = questionData?['title'] ?? 'Unknown Question';
                        
                        return Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: submission.score > 0 ? Colors.green : Colors.red,
                              child: Icon(
                                submission.score > 0 ? Icons.check : Icons.close,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                            title: Text(questionTitle),
                            subtitle: Text(_formatTimestamp(submission.submittedAt)),
                            trailing: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: submission.score > 0 
                                    ? Colors.green.withOpacity(0.1)
                                    : Colors.red.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '+${submission.score}',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: submission.score > 0 ? Colors.green : Colors.red,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ] else ...[
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: Column(
                      children: [
                        Icon(Icons.quiz_outlined, size: 48, color: Colors.grey),
                        SizedBox(height: 16),
                        Text(
                          'No submissions yet',
                          style: TextStyle(fontSize: 16, color: Colors.grey),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Start answering questions to see your progress!',
                          style: TextStyle(fontSize: 14, color: Colors.grey),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
  
  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(icon, size: 32, color: color),
            const SizedBox(height: 12),
            Text(
              value,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: const TextStyle(
                fontSize: 12,
                color: Colors.grey,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
  
  Color _getRankColor(int rank) {
    switch (rank) {
      case 1:
        return Colors.amber.shade600; // Gold
      case 2:
        return Colors.grey.shade500; // Silver
      case 3:
        return Colors.brown.shade400; // Bronze
      default:
        return Colors.blue.shade600;
    }
  }
  
  IconData _getRankIcon(int rank) {
    switch (rank) {
      case 1:
        return Icons.emoji_events;
      case 2:
        return Icons.emoji_events;
      case 3:
        return Icons.emoji_events;
      default:
        return Icons.star;
    }
  }
  
  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);
    
    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inHours < 1) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inDays < 1) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return '${(difference.inDays / 7).floor()}w ago';
    }
  }
  
  void _showTeamDetails(String teamId, String teamName) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(teamName),
        content: FutureBuilder<DocumentSnapshot>(
          future: _firestore.collection('teams').doc(teamId).get(),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const CircularProgressIndicator();
            }
            
            final teamData = snapshot.data!.data() as Map<String, dynamic>?;
            final members = teamData?['members'] as List? ?? [];
            final createdAt = teamData?['createdAt'] as Timestamp?;
            
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Members: ${members.length}'),
                const SizedBox(height: 8),
                if (createdAt != null)
                  Text('Created: ${_formatDate(createdAt.toDate())}'),
                const SizedBox(height: 16),
                const Text('Team Members:', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                ...members.take(5).map((memberId) => 
                  FutureBuilder<DocumentSnapshot>(
                    future: _firestore.collection('users').doc(memberId).get(),
                    builder: (context, userSnapshot) {
                      if (!userSnapshot.hasData) return const SizedBox();
                      final userData = userSnapshot.data!.data() as Map<String, dynamic>?;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text('• ${userData?['name'] ?? 'Unknown User'}'),
                      );
                    },
                  ),
                ),
                if (members.length > 5)
                  Text('... and ${members.length - 5} more'),
              ],
            );
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
  
  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
  
  Stream<QuerySnapshot> _getSubmissionsStream() {
    Query query = _firestore.collection('submissions');
    
    if (widget.huntId != null) {
      query = query.where('huntId', isEqualTo: widget.huntId);
    } else if (widget.eventId != null) {
      query = query.where('eventId', isEqualTo: widget.eventId);
    }
    
    return query.orderBy('submittedAt', descending: true).snapshots();
  }
  
  Stream<QuerySnapshot> _getRecentSubmissionsStream() {
    Query query = _firestore.collection('submissions');
    
    if (widget.huntId != null) {
      query = query.where('huntId', isEqualTo: widget.huntId);
    } else if (widget.eventId != null) {
      query = query.where('eventId', isEqualTo: widget.eventId);
    }
    
    return query
        .orderBy('submittedAt', descending: true)
        .limit(50)
        .snapshots();
  }
  
  Stream<QuerySnapshot> _getTeamSubmissionsStream(String teamId) {
    Query query = _firestore
        .collection('submissions')
        .where('teamId', isEqualTo: teamId);
    
    if (widget.huntId != null) {
      query = query.where('huntId', isEqualTo: widget.huntId);
    } else if (widget.eventId != null) {
      query = query.where('eventId', isEqualTo: widget.eventId);
    }
    
    return query.orderBy('submittedAt', descending: true).snapshots();
  }
  
  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }
}

class TeamScore {
  final String teamId;
  int totalScore;
  int submissionCount;
  int correctCount;
  
  TeamScore({
    required this.teamId,
    required this.totalScore,
    required this.submissionCount,
    required this.correctCount,
  });
}
