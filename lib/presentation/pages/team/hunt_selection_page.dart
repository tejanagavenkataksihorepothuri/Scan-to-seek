import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../models/hunt.dart';
import '../../../services/auth_service.dart';

class HuntSelectionPage extends StatefulWidget {
  const HuntSelectionPage({super.key});

  @override
  State<HuntSelectionPage> createState() => _HuntSelectionPageState();
}

class _HuntSelectionPageState extends State<HuntSelectionPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AuthService _authService = AuthService();
  
  String? currentTeamId;
  
  @override
  void initState() {
    super.initState();
    _loadCurrentTeam();
  }
  
  Future<void> _loadCurrentTeam() async {
    final userData = await _authService.getUserData(_authService.currentUserId!);
    setState(() {
      currentTeamId = userData?.teamId;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (currentTeamId == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Select Hunt'),
          backgroundColor: Theme.of(context).colorScheme.primary,
          foregroundColor: Colors.white,
        ),
        body: const Center(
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
                'You need to be part of a team to participate in hunts',
                style: TextStyle(fontSize: 14, color: Colors.grey),
              ),
            ],
          ),
        ),
      );
    }
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Select Hunt'),
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<QuerySnapshot>(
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
                  Icon(Icons.search, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    'No Active Hunts',
                    style: TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                  Text(
                    'Check back later for new treasure hunts!',
                    style: TextStyle(fontSize: 14, color: Colors.grey),
                  ),
                ],
              ),
            );
          }
          
          final hunts = snapshot.data!.docs;
          
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: hunts.length,
            itemBuilder: (context, index) {
              final doc = hunts[index];
              final hunt = Hunt.fromFirestore(doc, null);
              
              return Card(
                margin: const EdgeInsets.only(bottom: 16),
                elevation: 3,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              hunt.title,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          _buildStatusChip(hunt),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (hunt.description.isNotEmpty)
                        Text(
                          hunt.description,
                          style: const TextStyle(
                            fontSize: 16,
                            color: Colors.grey,
                          ),
                        ),
                      const SizedBox(height: 16),
                      
                      // Hunt Details
                      Row(
                        children: [
                          Icon(Icons.quiz, size: 20, color: Colors.blue.shade600),
                          const SizedBox(width: 8),
                          Text('${hunt.questionIds.length} questions'),
                          const SizedBox(width: 24),
                          Icon(Icons.schedule, size: 20, color: Colors.orange.shade600),
                          const SizedBox(width: 8),
                          Text(_formatDuration(hunt.startTime, hunt.endTime)),
                        ],
                      ),
                      
                      const SizedBox(height: 12),
                      
                      // Time Information
                      Row(
                        children: [
                          Icon(Icons.access_time, size: 20, color: Colors.green.shade600),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Starts: ${_formatDateTime(hunt.startTime)}',
                              style: const TextStyle(fontSize: 14),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.access_time, size: 20, color: Colors.red.shade600),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Ends: ${_formatDateTime(hunt.endTime)}',
                              style: const TextStyle(fontSize: 14),
                            ),
                          ),
                        ],
                      ),
                      
                      const SizedBox(height: 16),
                      
                      // Team Progress
                      FutureBuilder<int>(
                        future: _getTeamProgress(hunt.id),
                        builder: (context, progressSnapshot) {
                          final progress = progressSnapshot.data ?? 0;
                          final percentage = hunt.questionIds.isNotEmpty 
                              ? (progress / hunt.questionIds.length) 
                              : 0.0;
                          
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'Your Progress',
                                    style: TextStyle(fontWeight: FontWeight.w600),
                                  ),
                                  Text(
                                    '$progress/${hunt.questionIds.length} completed',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              LinearProgressIndicator(
                                value: percentage,
                                backgroundColor: Colors.grey.shade300,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  percentage == 1.0 ? Colors.green : Colors.blue,
                                ),
                              ),
                              const SizedBox(height: 12),
                            ],
                          );
                        },
                      ),
                      
                      // Action Button
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _canParticipateInHunt(hunt) 
                              ? () => _joinHunt(hunt)
                              : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _canParticipateInHunt(hunt)
                                ? Theme.of(context).colorScheme.primary
                                : Colors.grey,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          child: Text(
                            _getButtonText(hunt),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
  
  Widget _buildStatusChip(Hunt hunt) {
    final now = DateTime.now();
    Color color;
    String status;
    
    if (now.isBefore(hunt.startTime)) {
      color = Colors.orange;
      status = 'UPCOMING';
    } else if (now.isAfter(hunt.endTime)) {
      color = Colors.grey;
      status = 'ENDED';
    } else {
      color = Colors.green;
      status = 'ACTIVE';
    }
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
  
  bool _canParticipateInHunt(Hunt hunt) {
    final now = DateTime.now();
    return now.isAfter(hunt.startTime) && now.isBefore(hunt.endTime);
  }
  
  String _getButtonText(Hunt hunt) {
    final now = DateTime.now();
    
    if (now.isBefore(hunt.startTime)) {
      return 'Hunt Not Started';
    } else if (now.isAfter(hunt.endTime)) {
      return 'Hunt Ended';
    } else {
      return 'Join Hunt';
    }
  }
  
  Future<int> _getTeamProgress(String huntId) async {
    if (currentTeamId == null) return 0;
    
    try {
      final submissions = await _firestore
          .collection('submissions')
          .where('teamId', isEqualTo: currentTeamId)
          .where('huntId', isEqualTo: huntId)
          .get();
      
      return submissions.docs.length;
    } catch (e) {
      return 0;
    }
  }
  
  void _joinHunt(Hunt hunt) {
    Navigator.pushNamed(
      context,
      '/team/hunt-details',
      arguments: {'hunt': hunt},
    );
  }
  
  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.day}/${dateTime.month}/${dateTime.year} at ${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
  }
  
  String _formatDuration(DateTime start, DateTime end) {
    final duration = end.difference(start);
    final hours = duration.inHours;
    final minutes = duration.inMinutes % 60;
    
    if (hours > 0) {
      return '${hours}h ${minutes}m';
    } else {
      return '${minutes}m';
    }
  }
  
  Stream<QuerySnapshot> _getAvailableHuntsStream() {
    final now = DateTime.now();
    
    return _firestore
        .collection('hunts')
        .where('isActive', isEqualTo: true)
        .orderBy('startTime', descending: false)
        .snapshots();
  }
}
