import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../models/user_model.dart';
import '../../../models/treasure_hunt.dart';
import '../../../models/submission.dart';
import '../../../services/auth_service.dart';
import '../../blocs/auth/auth_bloc.dart';

class TeamDashboardPage extends StatefulWidget {
  const TeamDashboardPage({super.key});

  @override
  State<TeamDashboardPage> createState() => _TeamDashboardPageState();
}

class _TeamDashboardPageState extends State<TeamDashboardPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AuthService _authService = AuthService();
  UserModel? currentUser;
  String? currentTeamId;
  
  @override
  void initState() {
    super.initState();
    _loadCurrentUser();
  }
  
  Future<void> _loadCurrentUser() async {
    final user = await _authService.getUserData(_authService.currentUserId!);
    setState(() {
      currentUser = user;
      currentTeamId = user?.teamId;
    });
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Team Dashboard'),
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              context.read<AuthBloc>().add(AuthSignOutRequested());
            },
          ),
        ],
      ),
      body: currentUser == null
          ? const Center(child: CircularProgressIndicator())
          : currentTeamId == null
              ? _buildNoTeamView()
              : Column(
                  children: [
                    // Team Info Card
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.all(16),
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Theme.of(context).colorScheme.primary,
                            Theme.of(context).colorScheme.primary.withOpacity(0.8),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: StreamBuilder<DocumentSnapshot>(
                        stream: _firestore.collection('teams').doc(currentTeamId).snapshots(),
                        builder: (context, snapshot) {
                          if (!snapshot.hasData) {
                            return const Center(child: CircularProgressIndicator());
                          }
                          
                          final teamData = snapshot.data!.data() as Map<String, dynamic>?;
                          final teamName = teamData?['name'] ?? 'Unknown Team';
                          final memberCount = (teamData?['members'] as List?)?.length ?? 0;
                          
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Welcome Team!',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                teamName,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '$memberCount members • ${currentUser?.name}',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.9),
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                    
                    // Stats Row
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: [
                          Expanded(child: _buildStatCard('Active Hunts', _getActiveHuntsStream(), Icons.search, Colors.blue)),
                          const SizedBox(width: 8),
                          Expanded(child: _buildStatCard('Completed', _getCompletedHuntsStream(), Icons.check_circle, Colors.green)),
                          const SizedBox(width: 8),
                          Expanded(child: _buildStatCard('Score', _getTotalScoreStream(), Icons.stars, Colors.orange)),
                        ],
                      ),
                    ),
                    
                    const SizedBox(height: 16),
                    
                    // Quick Actions
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: [
                          Expanded(
                            child: _buildActionCard(
                              'Scan QR Code',
                              'Start scanning',
                              Icons.qr_code_scanner,
                              Colors.blue,
                              () => _openQRScanner(),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _buildActionCard(
                              'Leaderboard',
                              'View rankings',
                              Icons.leaderboard,
                              Colors.green,
                              () => Navigator.pushNamed(context, '/team/leaderboard'),
                            ),
                          ),
                        ],
                      ),
                    ),
                    
                    const SizedBox(height: 16),
                    
                    // Available Hunts
                    Expanded(
                      child: Container(
                        margin: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.grey.withOpacity(0.1),
                              spreadRadius: 2,
                              blurRadius: 8,
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Padding(
                              padding: EdgeInsets.all(16),
                              child: Text(
                                'Available Treasure Hunts',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            Expanded(
                              child: StreamBuilder<QuerySnapshot>(
                                stream: _getAvailableHuntsStream(),
                                builder: (context, snapshot) {
                                  if (snapshot.connectionState == ConnectionState.waiting) {
                                    return const Center(child: CircularProgressIndicator());
                                  }
                                  
                                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                                    return const Center(
                                      child: Column(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Icon(Icons.search_off, size: 48, color: Colors.grey),
                                          SizedBox(height: 8),
                                          Text('No treasure hunts available'),
                                          Text('Check back later for new adventures!'),
                                        ],
                                      ),
                                    );
                                  }
                                  
                                  return ListView.builder(
                                    padding: const EdgeInsets.symmetric(horizontal: 16),
                                    itemCount: snapshot.data!.docs.length,
                                    itemBuilder: (context, index) {
                                      final doc = snapshot.data!.docs[index];
                                      final hunt = TreasureHunt.fromFirestore(doc);
                                      return _buildHuntCard(hunt);
                                    },
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
      floatingActionButton: currentTeamId != null
          ? FloatingActionButton(
              onPressed: () => _openQRScanner(),
              tooltip: 'Scan QR Code',
              child: const Icon(Icons.qr_code_scanner),
            )
          : null,
    );
  }
  
  Widget _buildNoTeamView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.group_off,
            size: 64,
            color: Colors.grey,
          ),
          const SizedBox(height: 16),
          const Text(
            'No Team Assigned',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Please contact your coordinator to be assigned to a team.',
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () => _loadCurrentUser(),
            child: const Text('Refresh'),
          ),
        ],
      ),
    );
  }
  
  Widget _buildStatCard(String title, Stream stream, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 2,
            blurRadius: 8,
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(icon, size: 28, color: color),
          const SizedBox(height: 8),
          StreamBuilder(
            stream: stream,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                );
              }
              
              String displayValue = '0';
              if (title == 'Score') {
                displayValue = snapshot.data?.toString() ?? '0';
              } else if (snapshot.hasData) {
                displayValue = (snapshot.data as QuerySnapshot).docs.length.toString();
              }
              
              return Text(
                displayValue,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              );
            },
          ),
          const SizedBox(height: 4),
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
  
  Widget _buildActionCard(String title, String subtitle, IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.1),
              spreadRadius: 2,
              blurRadius: 8,
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 12,
                color: Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildHuntCard(TreasureHunt hunt) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
      ),
      child: StreamBuilder<QuerySnapshot>(
        stream: _getTeamSubmissionsStream(hunt.id),
        builder: (context, submissionSnapshot) {
          final submissions = submissionSnapshot.data?.docs ?? [];
          final progress = submissions.length;
          final total = hunt.questions.length;
          final isCompleted = progress >= total;
          
          return ListTile(
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isCompleted 
                    ? Colors.green.withOpacity(0.1) 
                    : hunt.isActive 
                        ? Colors.blue.withOpacity(0.1) 
                        : Colors.grey.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                isCompleted 
                    ? Icons.check_circle 
                    : hunt.isActive 
                        ? Icons.play_circle 
                        : Icons.pause_circle,
                color: isCompleted 
                    ? Colors.green 
                    : hunt.isActive 
                        ? Colors.blue 
                        : Colors.grey,
              ),
            ),
            title: Text(
              hunt.title,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(hunt.description),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Expanded(
                      child: LinearProgressIndicator(
                        value: total > 0 ? progress / total : 0,
                        backgroundColor: Colors.grey[300],
                        valueColor: AlwaysStoppedAnimation<Color>(
                          isCompleted ? Colors.green : Colors.blue,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '$progress/$total',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              ],
            ),
            trailing: Icon(
              Icons.arrow_forward_ios,
              size: 16,
              color: Colors.grey[400],
            ),
            onTap: () => Navigator.pushNamed(
              context,
              '/team/hunt-details',
              arguments: hunt.id,
            ),
          );
        },
      ),
    );
  }
  
  void _openQRScanner() {
    Navigator.pushNamed(context, '/team/qr-scanner');
  }
  
  Stream<QuerySnapshot> _getActiveHuntsStream() {
    if (currentTeamId == null) return const Stream.empty();
    return _firestore
        .collection('treasure_hunts')
        .where('isActive', isEqualTo: true)
        .where('teamIds', arrayContains: currentTeamId)
        .snapshots();
  }
  
  Stream<QuerySnapshot> _getCompletedHuntsStream() {
    if (currentTeamId == null) return const Stream.empty();
    return _firestore
        .collection('submissions')
        .where('teamId', isEqualTo: currentTeamId)
        .where('isCompleted', isEqualTo: true)
        .snapshots();
  }
  
  Stream<int> _getTotalScoreStream() {
    if (currentTeamId == null) return Stream.value(0);
    return _firestore
        .collection('submissions')
        .where('teamId', isEqualTo: currentTeamId)
        .snapshots()
        .map((snapshot) {
      int totalScore = 0;
      for (var doc in snapshot.docs) {
        final submission = Submission.fromFirestore(doc, null);
        totalScore += submission.score;
      }
      return totalScore;
    });
  }
  
  Stream<QuerySnapshot> _getAvailableHuntsStream() {
    return _firestore
        .collection('treasure_hunts')
        .where('isActive', isEqualTo: true)
        .snapshots();
  }
  
  Stream<QuerySnapshot> _getTeamSubmissionsStream(String huntId) {
    if (currentTeamId == null) return const Stream.empty();
    return _firestore
        .collection('submissions')
        .where('teamId', isEqualTo: currentTeamId)
        .where('huntId', isEqualTo: huntId)
        .snapshots();
  }
}
