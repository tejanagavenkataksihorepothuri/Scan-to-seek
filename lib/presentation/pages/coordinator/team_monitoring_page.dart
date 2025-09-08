import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/constants.dart';
import '../../../services/auth_service.dart';

class TeamMonitoringPage extends StatefulWidget {
  const TeamMonitoringPage({super.key});

  @override
  State<TeamMonitoringPage> createState() => _TeamMonitoringPageState();
}

class _TeamMonitoringPageState extends State<TeamMonitoringPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AuthService _authService = AuthService();
  final TextEditingController _searchController = TextEditingController();
  
  String _searchQuery = '';
  String _statusFilter = 'all';
  String _huntFilter = 'all';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Team Monitoring'),
        backgroundColor: const Color(AppConstants.primaryBlue),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              setState(() {});
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Search and Filter Section
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.grey.shade50,
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search teams...',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  onChanged: (value) {
                    setState(() {
                      _searchQuery = value.toLowerCase();
                    });
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _buildFilterChip('Status: ${_statusFilter.toUpperCase()}', () => _showStatusFilter()),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildFilterChip('Hunt: ${_huntFilter == 'all' ? 'ALL' : _huntFilter}', () => _showHuntFilter()),
                    ),
                  ],
                ),
              ],
            ),
          ),
          
          // Real-time Statistics Banner
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.blue.shade50,
            child: FutureBuilder<Map<String, int>>(
              future: _getOverallStatistics(),
              builder: (context, snapshot) {
                final stats = snapshot.data ?? {};
                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildStatItem('Total Teams', stats['totalTeams'] ?? 0, Icons.groups, Colors.blue),
                    _buildStatItem('Active', stats['activeTeams'] ?? 0, Icons.play_circle, Colors.green),
                    _buildStatItem('Completed', stats['completedTeams'] ?? 0, Icons.check_circle, Colors.orange),
                    _buildStatItem('Inactive', stats['inactiveTeams'] ?? 0, Icons.pause_circle, Colors.grey),
                  ],
                );
              },
            ),
          ),
          
          // Teams List
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _getTeamsStream(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.groups, size: 64, color: Colors.grey),
                        SizedBox(height: 16),
                        Text(
                          'No teams found',
                          style: TextStyle(fontSize: 18, color: Colors.grey),
                        ),
                        Text(
                          'Teams will appear here once they join',
                          style: TextStyle(fontSize: 14, color: Colors.grey),
                        ),
                      ],
                    ),
                  );
                }
                
                // Filter teams based on search and filters
                final teams = snapshot.data!.docs.where((doc) {
                  final teamData = doc.data() as Map<String, dynamic>;
                  final name = (teamData['name'] ?? '').toString().toLowerCase();
                  final status = teamData['status'] ?? 'active';
                  final currentHunt = teamData['currentHunt'] ?? '';
                  
                  final searchMatch = _searchQuery.isEmpty || name.contains(_searchQuery);
                  final statusMatch = _statusFilter == 'all' || status == _statusFilter;
                  final huntMatch = _huntFilter == 'all' || currentHunt == _huntFilter;
                  
                  return searchMatch && statusMatch && huntMatch;
                }).toList();
                
                if (teams.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.search_off, size: 64, color: Colors.grey),
                        SizedBox(height: 16),
                        Text(
                          'No teams match your filters',
                          style: TextStyle(fontSize: 18, color: Colors.grey),
                        ),
                      ],
                    ),
                  );
                }
                
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: teams.length,
                  itemBuilder: (context, index) {
                    final doc = teams[index];
                    final teamData = doc.data() as Map<String, dynamic>;
                    
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      elevation: 2,
                      child: ExpansionTile(
                        leading: CircleAvatar(
                          backgroundColor: _getStatusColor(teamData['status']),
                          child: Text(
                            teamData['name']?.toString().substring(0, 1).toUpperCase() ?? 'T',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                          ),
                        ),
                        title: Text(
                          teamData['name'] ?? 'Unnamed Team',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                _buildStatusChip(teamData['status'] ?? 'active'),
                                const SizedBox(width: 8),
                                Icon(Icons.star, size: 16, color: Colors.amber.shade600),
                                Text(' ${teamData['score'] ?? 0} pts'),
                              ],
                            ),
                            if (teamData['currentHunt'] != null && teamData['currentHunt'].toString().isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  'Current Hunt: ${teamData['currentHunt']}',
                                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                                ),
                              ),
                          ],
                        ),
                        trailing: PopupMenuButton<String>(
                          onSelected: (value) {
                            switch (value) {
                              case 'view':
                                _showTeamDetails(doc.id, teamData);
                                break;
                              case 'progress':
                                _showProgressDetails(doc.id, teamData);
                                break;
                              case 'message':
                                _showMessageDialog(doc.id, teamData['name']);
                                break;
                            }
                          },
                          itemBuilder: (context) => [
                            const PopupMenuItem(
                              value: 'view',
                              child: Row(
                                children: [
                                  Icon(Icons.visibility, size: 20),
                                  SizedBox(width: 8),
                                  Text('View Details'),
                                ],
                              ),
                            ),
                            const PopupMenuItem(
                              value: 'progress',
                              child: Row(
                                children: [
                                  Icon(Icons.trending_up, size: 20),
                                  SizedBox(width: 8),
                                  Text('View Progress'),
                                ],
                              ),
                            ),
                            const PopupMenuItem(
                              value: 'message',
                              child: Row(
                                children: [
                                  Icon(Icons.message, size: 20),
                                  SizedBox(width: 8),
                                  Text('Send Message'),
                                ],
                              ),
                            ),
                          ],
                        ),
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              children: [
                                // Team Members
                                if (teamData['members'] != null && teamData['members'] is List)
                                  _buildMembersSection(teamData['members']),
                                
                                const SizedBox(height: 16),
                                
                                // Live Progress
                                FutureBuilder<Map<String, dynamic>>(
                                  future: _getTeamProgress(doc.id),
                                  builder: (context, progressSnapshot) {
                                    final progress = progressSnapshot.data ?? {};
                                    return _buildProgressSection(progress);
                                  },
                                ),
                                
                                const SizedBox(height: 16),
                                
                                // Recent Activity
                                FutureBuilder<List<Map<String, dynamic>>>(
                                  future: _getRecentActivity(doc.id),
                                  builder: (context, activitySnapshot) {
                                    final activities = activitySnapshot.data ?? [];
                                    return _buildRecentActivitySection(activities);
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildFilterChip(String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.blue.shade50,
          border: Border.all(color: Colors.blue.shade200),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: Colors.blue.shade700,
                  fontWeight: FontWeight.w500,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 4),
            Icon(Icons.arrow_drop_down, color: Colors.blue.shade700, size: 20),
          ],
        ),
      ),
    );
  }
  
  Widget _buildStatItem(String label, int value, IconData icon, Color color) {
    return Column(
      children: [
        Icon(icon, color: color, size: 24),
        const SizedBox(height: 4),
        Text(
          value.toString(),
          style: const TextStyle(
            fontSize: 18,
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
  
  Widget _buildStatusChip(String status) {
    final color = _getStatusColor(status);
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
  
  Widget _buildMembersSection(List members) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Team Members',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: members.map((member) {
            return Chip(
              avatar: CircleAvatar(
                backgroundColor: Colors.blue.shade100,
                child: Text(
                  member.toString().substring(0, 1).toUpperCase(),
                  style: TextStyle(color: Colors.blue.shade700),
                ),
              ),
              label: Text(member.toString()),
            );
          }).toList(),
        ),
      ],
    );
  }
  
  Widget _buildProgressSection(Map<String, dynamic> progress) {
    final completedQuestions = progress['completedQuestions'] ?? 0;
    final totalQuestions = progress['totalQuestions'] ?? 1;
    final percentage = (completedQuestions / totalQuestions * 100).round();
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Hunt Progress',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 8),
        LinearProgressIndicator(
          value: completedQuestions / totalQuestions,
          backgroundColor: Colors.grey.shade300,
          valueColor: AlwaysStoppedAnimation<Color>(Colors.blue.shade600),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('$completedQuestions / $totalQuestions questions'),
            Text('$percentage%'),
          ],
        ),
      ],
    );
  }
  
  Widget _buildRecentActivitySection(List<Map<String, dynamic>> activities) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Recent Activity',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 8),
        if (activities.isEmpty)
          const Text(
            'No recent activity',
            style: TextStyle(color: Colors.grey),
          )
        else
          Column(
            children: activities.take(3).map((activity) {
              return ListTile(
                dense: true,
                leading: Icon(
                  _getActivityIcon(activity['type']),
                  size: 20,
                  color: Colors.blue.shade600,
                ),
                title: Text(
                  activity['description'] ?? 'Activity',
                  style: const TextStyle(fontSize: 14),
                ),
                subtitle: Text(
                  _formatTimestamp(activity['timestamp']),
                  style: const TextStyle(fontSize: 12),
                ),
              );
            }).toList(),
          ),
      ],
    );
  }
  
  void _showStatusFilter() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Filter by Status'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: ['all', 'active', 'completed', 'inactive'].map((status) {
            return RadioListTile<String>(
              title: Text(status.toUpperCase()),
              value: status,
              groupValue: _statusFilter,
              onChanged: (value) {
                setState(() {
                  _statusFilter = value!;
                });
                Navigator.pop(context);
              },
            );
          }).toList(),
        ),
      ),
    );
  }
  
  void _showHuntFilter() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Filter by Hunt'),
        content: StreamBuilder<QuerySnapshot>(
          stream: _firestore.collection('hunts').snapshots(),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const CircularProgressIndicator();
            }
            
            final hunts = ['all', ...snapshot.data!.docs.map((doc) => doc.id)];
            
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: hunts.map((hunt) {
                return RadioListTile<String>(
                  title: Text(hunt == 'all' ? 'ALL' : hunt),
                  value: hunt,
                  groupValue: _huntFilter,
                  onChanged: (value) {
                    setState(() {
                      _huntFilter = value!;
                    });
                    Navigator.pop(context);
                  },
                );
              }).toList(),
            );
          },
        ),
      ),
    );
  }
  
  void _showTeamDetails(String teamId, Map<String, dynamic> teamData) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(teamData['name'] ?? 'Team Details'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildDetailRow('Score', '${teamData['score'] ?? 0} points'),
              _buildDetailRow('Status', teamData['status'] ?? 'active'),
              _buildDetailRow('Created', _formatTimestamp(teamData['createdAt'])),
              if (teamData['currentHunt'] != null)
                _buildDetailRow('Current Hunt', teamData['currentHunt']),
              if (teamData['members'] != null)
                _buildDetailRow('Members', '${teamData['members'].length} members'),
            ],
          ),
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
  
  void _showProgressDetails(String teamId, Map<String, dynamic> teamData) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${teamData['name']} - Progress'),
        content: SizedBox(
          width: double.maxFinite,
          child: FutureBuilder<List<Map<String, dynamic>>>(
            future: _getDetailedProgress(teamId),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              
              final submissions = snapshot.data ?? [];
              
              if (submissions.isEmpty) {
                return const Center(child: Text('No submissions yet'));
              }
              
              return ListView.builder(
                shrinkWrap: true,
                itemCount: submissions.length,
                itemBuilder: (context, index) {
                  final submission = submissions[index];
                  return ListTile(
                    leading: Icon(
                      submission['isCorrect'] ? Icons.check_circle : Icons.cancel,
                      color: submission['isCorrect'] ? Colors.green : Colors.red,
                    ),
                    title: Text(submission['questionTitle'] ?? 'Question ${index + 1}'),
                    subtitle: Text('Score: ${submission['score']} / ${submission['maxScore']}'),
                    trailing: Text(_formatTimestamp(submission['submittedAt'])),
                  );
                },
              );
            },
          ),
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
  
  void _showMessageDialog(String teamId, String? teamName) {
    final messageController = TextEditingController();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Send Message to ${teamName ?? 'Team'}'),
        content: TextField(
          controller: messageController,
          decoration: const InputDecoration(
            hintText: 'Enter your message...',
            border: OutlineInputBorder(),
          ),
          maxLines: 3,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (messageController.text.trim().isNotEmpty) {
                await _sendMessageToTeam(teamId, messageController.text.trim());
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Message sent successfully')),
                );
              }
            },
            child: const Text('Send'),
          ),
        ],
      ),
    );
  }
  
  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
  
  Color _getStatusColor(String? status) {
    switch (status) {
      case 'active':
        return Colors.green;
      case 'completed':
        return Colors.blue;
      case 'inactive':
        return Colors.grey;
      default:
        return Colors.orange;
    }
  }
  
  IconData _getActivityIcon(String? type) {
    switch (type) {
      case 'submission':
        return Icons.assignment_turned_in;
      case 'hunt_started':
        return Icons.play_arrow;
      case 'hunt_completed':
        return Icons.check_circle;
      default:
        return Icons.timeline;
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
    
    final now = DateTime.now();
    final difference = now.difference(dateTime);
    
    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inHours < 1) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inDays < 1) {
      return '${difference.inHours}h ago';
    } else {
      return '${difference.inDays}d ago';
    }
  }
  
  Future<Map<String, int>> _getOverallStatistics() async {
    try {
      final teams = await _firestore.collection('teams').get();
      
      int totalTeams = teams.docs.length;
      int activeTeams = 0;
      int completedTeams = 0;
      int inactiveTeams = 0;
      
      for (var doc in teams.docs) {
        final data = doc.data();
        final status = data['status'] ?? 'active';
        
        switch (status) {
          case 'active':
            activeTeams++;
            break;
          case 'completed':
            completedTeams++;
            break;
          case 'inactive':
            inactiveTeams++;
            break;
        }
      }
      
      return {
        'totalTeams': totalTeams,
        'activeTeams': activeTeams,
        'completedTeams': completedTeams,
        'inactiveTeams': inactiveTeams,
      };
    } catch (e) {
      return {
        'totalTeams': 0,
        'activeTeams': 0,
        'completedTeams': 0,
        'inactiveTeams': 0,
      };
    }
  }
  
  Future<Map<String, dynamic>> _getTeamProgress(String teamId) async {
    try {
      final submissions = await _firestore
          .collection('submissions')
          .where('teamId', isEqualTo: teamId)
          .get();
      
      final team = await _firestore.collection('teams').doc(teamId).get();
      final teamData = team.data() ?? {};
      final currentHunt = teamData['currentHunt'];
      
      if (currentHunt == null) {
        return {'completedQuestions': 0, 'totalQuestions': 1};
      }
      
      final hunt = await _firestore.collection('hunts').doc(currentHunt).get();
      final huntData = hunt.data() ?? {};
      final questions = huntData['questions'] ?? [];
      
      return {
        'completedQuestions': submissions.docs.length,
        'totalQuestions': questions.length > 0 ? questions.length : 1,
      };
    } catch (e) {
      return {'completedQuestions': 0, 'totalQuestions': 1};
    }
  }
  
  Future<List<Map<String, dynamic>>> _getRecentActivity(String teamId) async {
    try {
      final submissions = await _firestore
          .collection('submissions')
          .where('teamId', isEqualTo: teamId)
          .orderBy('submittedAt', descending: true)
          .limit(5)
          .get();
      
      return submissions.docs.map((doc) {
        final data = doc.data();
        return {
          'type': 'submission',
          'description': 'Submitted answer for question',
          'timestamp': data['submittedAt'],
        };
      }).toList();
    } catch (e) {
      return [];
    }
  }
  
  Future<List<Map<String, dynamic>>> _getDetailedProgress(String teamId) async {
    try {
      final submissions = await _firestore
          .collection('submissions')
          .where('teamId', isEqualTo: teamId)
          .orderBy('submittedAt', descending: true)
          .get();
      
      return submissions.docs.map((doc) {
        final data = doc.data();
        return {
          'questionTitle': data['questionTitle'] ?? 'Question',
          'score': data['score'] ?? 0,
          'maxScore': data['maxScore'] ?? 100,
          'isCorrect': data['isCorrect'] ?? false,
          'submittedAt': data['submittedAt'],
        };
      }).toList();
    } catch (e) {
      return [];
    }
  }
  
  Future<void> _sendMessageToTeam(String teamId, String message) async {
    try {
      await _firestore.collection('messages').add({
        'teamId': teamId,
        'message': message,
        'fromCoordinator': true,
        'senderId': _authService.currentUserId,
        'timestamp': FieldValue.serverTimestamp(),
        'read': false,
      });
    } catch (e) {
      throw Exception('Failed to send message: $e');
    }
  }
  
  Stream<QuerySnapshot> _getTeamsStream() {
    return _firestore
        .collection('teams')
        .orderBy('score', descending: true)
        .snapshots();
  }
  
  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}
