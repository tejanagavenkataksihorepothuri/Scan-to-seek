import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/constants.dart';

class GlobalAnalyticsPage extends StatefulWidget {
  const GlobalAnalyticsPage({super.key});

  @override
  State<GlobalAnalyticsPage> createState() => _GlobalAnalyticsPageState();
}

class _GlobalAnalyticsPageState extends State<GlobalAnalyticsPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  String _selectedPeriod = '7d';
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Global Analytics'),
        backgroundColor: const Color(AppConstants.primaryBlue),
        foregroundColor: Colors.white,
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) {
              setState(() {
                _selectedPeriod = value;
              });
            },
            itemBuilder: (context) => [
              const PopupMenuItem(value: '7d', child: Text('Last 7 days')),
              const PopupMenuItem(value: '30d', child: Text('Last 30 days')),
              const PopupMenuItem(value: '90d', child: Text('Last 90 days')),
              const PopupMenuItem(value: 'all', child: Text('All time')),
            ],
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_getPeriodLabel(_selectedPeriod)),
                  const Icon(Icons.arrow_drop_down),
                ],
              ),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          setState(() {});
        },
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Overview Cards
              FutureBuilder<Map<String, dynamic>>(
                future: _getOverviewStats(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  
                  final stats = snapshot.data ?? {};
                  
                  return GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 1.5,
                    children: [
                      _buildOverviewCard(
                        'Total Events',
                        stats['events'].toString(),
                        Icons.event,
                        Colors.blue,
                      ),
                      _buildOverviewCard(
                        'Active Teams',
                        stats['teams'].toString(),
                        Icons.groups,
                        Colors.green,
                      ),
                      _buildOverviewCard(
                        'Total Hunts',
                        stats['hunts'].toString(),
                        Icons.search,
                        Colors.orange,
                      ),
                      _buildOverviewCard(
                        'Coordinators',
                        stats['coordinators'].toString(),
                        Icons.person,
                        Colors.purple,
                      ),
                    ],
                  );
                },
              ),
              
              const SizedBox(height: 24),
              
              // Activity Chart Section
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Activity Overview',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 200,
                        child: FutureBuilder<List<Map<String, dynamic>>>(
                          future: _getActivityData(),
                          builder: (context, snapshot) {
                            if (snapshot.connectionState == ConnectionState.waiting) {
                              return const Center(child: CircularProgressIndicator());
                            }
                            
                            if (!snapshot.hasData || snapshot.data!.isEmpty) {
                              return const Center(
                                child: Text('No activity data available'),
                              );
                            }
                            
                            final data = snapshot.data!;
                            return _buildActivityChart(data);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              
              const SizedBox(height: 24),
              
              // Recent Events Section
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Recent Events',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      StreamBuilder<QuerySnapshot>(
                        stream: _firestore
                            .collection('events')
                            .orderBy('createdAt', descending: true)
                            .limit(5)
                            .snapshots(),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState == ConnectionState.waiting) {
                            return const Center(child: CircularProgressIndicator());
                          }
                          
                          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                            return const Center(
                              child: Text('No recent events'),
                            );
                          }
                          
                          return ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: snapshot.data!.docs.length,
                            separatorBuilder: (context, index) => const Divider(),
                            itemBuilder: (context, index) {
                              final event = snapshot.data!.docs[index].data() as Map<String, dynamic>;
                              return _buildEventListItem(event);
                            },
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
              
              const SizedBox(height: 24),
              
              // Team Performance Section
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Top Performing Teams',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      FutureBuilder<List<Map<String, dynamic>>>(
                        future: _getTopTeams(),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState == ConnectionState.waiting) {
                            return const Center(child: CircularProgressIndicator());
                          }
                          
                          if (!snapshot.hasData || snapshot.data!.isEmpty) {
                            return const Center(
                              child: Text('No team data available'),
                            );
                          }
                          
                          return ListView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: snapshot.data!.length,
                            itemBuilder: (context, index) {
                              final team = snapshot.data![index];
                              return _buildTeamRankingItem(team, index + 1);
                            },
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
              
              const SizedBox(height: 24),
              
              // Hunt Statistics Section
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Hunt Statistics',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      FutureBuilder<Map<String, dynamic>>(
                        future: _getHuntStatistics(),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState == ConnectionState.waiting) {
                            return const Center(child: CircularProgressIndicator());
                          }
                          
                          final stats = snapshot.data ?? {};
                          
                          return Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: _buildStatTile(
                                      'Total Questions',
                                      stats['totalQuestions']?.toString() ?? '0',
                                      Icons.quiz,
                                      Colors.blue,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: _buildStatTile(
                                      'Completed Hunts',
                                      stats['completedHunts']?.toString() ?? '0',
                                      Icons.check_circle,
                                      Colors.green,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: _buildStatTile(
                                      'Average Score',
                                      '${stats['averageScore']?.toStringAsFixed(1) ?? '0.0'}%',
                                      Icons.trending_up,
                                      Colors.orange,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: _buildStatTile(
                                      'Active Hunts',
                                      stats['activeHunts']?.toString() ?? '0',
                                      Icons.play_circle,
                                      Colors.purple,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
  
  Widget _buildOverviewCard(String title, String value, IconData icon, Color color) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 32, color: color),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              title,
              style: const TextStyle(
                fontSize: 14,
                color: Colors.grey,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildActivityChart(List<Map<String, dynamic>> data) {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: data.map((item) {
                final maxValue = data.map((e) => e['value'] as int).reduce((a, b) => a > b ? a : b);
                final height = (item['value'] as int) / maxValue * 120;
                
                return Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Container(
                      width: 30,
                      height: height,
                      decoration: BoxDecoration(
                        color: Colors.blue.shade400,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      item['label'],
                      style: const TextStyle(fontSize: 12),
                    ),
                  ],
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildEventListItem(Map<String, dynamic> event) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: Colors.blue.shade100,
        child: Icon(Icons.event, color: Colors.blue.shade700),
      ),
      title: Text(event['name'] ?? 'Unnamed Event'),
      subtitle: Text(event['location'] ?? 'No location'),
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: _getStatusColor(event['status']).withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          (event['status'] ?? 'active').toUpperCase(),
          style: TextStyle(
            color: _getStatusColor(event['status']),
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
  
  Widget _buildTeamRankingItem(Map<String, dynamic> team, int rank) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: _getRankColor(rank),
        child: Text(
          '$rank',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      title: Text(team['name'] ?? 'Team $rank'),
      subtitle: Text('Score: ${team['score'] ?? 0}'),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.star, color: Colors.amber.shade600, size: 16),
          const SizedBox(width: 4),
          Text('${team['completedHunts'] ?? 0} hunts'),
        ],
      ),
    );
  }
  
  Widget _buildStatTile(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            title,
            style: const TextStyle(
              fontSize: 12,
              color: Colors.grey,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
  
  Color _getStatusColor(String? status) {
    switch (status) {
      case 'active':
        return Colors.green;
      case 'upcoming':
        return Colors.orange;
      case 'completed':
        return Colors.grey;
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.grey;
    }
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
  
  String _getPeriodLabel(String period) {
    switch (period) {
      case '7d':
        return 'Last 7 days';
      case '30d':
        return 'Last 30 days';
      case '90d':
        return 'Last 90 days';
      case 'all':
        return 'All time';
      default:
        return 'Last 7 days';
    }
  }
  
  Future<Map<String, dynamic>> _getOverviewStats() async {
    try {
      final events = await _firestore.collection('events').get();
      final teams = await _firestore.collection('teams').get();
      final hunts = await _firestore.collection('hunts').get();
      final coordinators = await _firestore
          .collection('users')
          .where('role', isEqualTo: 'coordinator')
          .get();
      
      return {
        'events': events.docs.length,
        'teams': teams.docs.length,
        'hunts': hunts.docs.length,
        'coordinators': coordinators.docs.length,
      };
    } catch (e) {
      return {
        'events': 0,
        'teams': 0,
        'hunts': 0,
        'coordinators': 0,
      };
    }
  }
  
  Future<List<Map<String, dynamic>>> _getActivityData() async {
    // Generate mock activity data for the last 7 days
    final now = DateTime.now();
    final data = <Map<String, dynamic>>[];
    
    for (int i = 6; i >= 0; i--) {
      final date = now.subtract(Duration(days: i));
      final dayName = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][date.weekday - 1];
      
      // In a real app, you would query actual activity data
      data.add({
        'label': dayName,
        'value': (i * 3 + 5) % 20 + 5, // Mock data
      });
    }
    
    return data;
  }
  
  Future<List<Map<String, dynamic>>> _getTopTeams() async {
    try {
      final teams = await _firestore
          .collection('teams')
          .orderBy('score', descending: true)
          .limit(5)
          .get();
      
      return teams.docs.map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          'name': data['name'],
          'score': data['score'] ?? 0,
          'completedHunts': data['completedHunts'] ?? 0,
        };
      }).toList();
    } catch (e) {
      return [];
    }
  }
  
  Future<Map<String, dynamic>> _getHuntStatistics() async {
    try {
      final hunts = await _firestore.collection('hunts').get();
      final questions = await _firestore.collection('questions').get();
      final submissions = await _firestore.collection('submissions').get();
      
      final completedHunts = hunts.docs.where((doc) {
        final data = doc.data();
        return data['status'] == 'completed';
      }).length;
      
      final activeHunts = hunts.docs.where((doc) {
        final data = doc.data();
        return data['status'] == 'active';
      }).length;
      
      double averageScore = 0;
      if (submissions.docs.isNotEmpty) {
        final totalScore = submissions.docs.fold<double>(0, (sum, doc) {
          final data = doc.data();
          return sum + (data['score'] ?? 0);
        });
        averageScore = totalScore / submissions.docs.length;
      }
      
      return {
        'totalQuestions': questions.docs.length,
        'completedHunts': completedHunts,
        'activeHunts': activeHunts,
        'averageScore': averageScore,
      };
    } catch (e) {
      return {
        'totalQuestions': 0,
        'completedHunts': 0,
        'activeHunts': 0,
        'averageScore': 0.0,
      };
    }
  }
}
