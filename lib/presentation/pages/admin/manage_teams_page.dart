import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/constants.dart';
import '../../../models/team.dart';
import '../../../services/auth_service.dart';

class ManageTeamsPage extends StatefulWidget {
  const ManageTeamsPage({super.key});

  @override
  State<ManageTeamsPage> createState() => _ManageTeamsPageState();
}

class _ManageTeamsPageState extends State<ManageTeamsPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AuthService _authService = AuthService();
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Teams'),
        backgroundColor: const Color(AppConstants.primaryBlue),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _showCreateTeamDialog,
          ),
        ],
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search teams...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Colors.grey.shade100,
              ),
              onChanged: (value) {
                setState(() {
                  _searchQuery = value.toLowerCase();
                });
              },
            ),
          ),
          
          // Teams List
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _firestore.collection('teams').snapshots(),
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
                          'Create a team to get started',
                          style: TextStyle(fontSize: 14, color: Colors.grey),
                        ),
                      ],
                    ),
                  );
                }
                
                // Filter teams based on search query
                final teams = snapshot.data!.docs.where((doc) {
                  final teamData = doc.data() as Map<String, dynamic>;
                  final teamName = (teamData['name'] ?? '').toString().toLowerCase();
                  return teamName.contains(_searchQuery);
                }).toList();
                
                if (teams.isEmpty && _searchQuery.isNotEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.search_off, size: 64, color: Colors.grey),
                        SizedBox(height: 16),
                        Text(
                          'No teams match your search',
                          style: TextStyle(fontSize: 18, color: Colors.grey),
                        ),
                      ],
                    ),
                  );
                }
                
                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: teams.length,
                  itemBuilder: (context, index) {
                    final doc = teams[index];
                    final teamData = doc.data() as Map<String, dynamic>;
                    final team = Team.fromFirestore(doc, null);
                    
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      elevation: 2,
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(16),
                        leading: CircleAvatar(
                          backgroundColor: const Color(AppConstants.primaryBlue),
                          child: Text(
                            team.name.isNotEmpty ? team.name[0].toUpperCase() : 'T',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        title: Text(
                          team.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Icon(Icons.people, size: 16, color: Colors.grey.shade600),
                                const SizedBox(width: 4),
                                Text('${team.members.length} members'),
                                const SizedBox(width: 16),
                                Icon(Icons.schedule, size: 16, color: Colors.grey.shade600),
                                const SizedBox(width: 4),
                                Text(_formatDate(team.createdAt)),
                              ],
                            ),
                            const SizedBox(height: 8),
                            _buildTeamStats(team.id),
                          ],
                        ),
                        trailing: PopupMenuButton<String>(
                          onSelected: (value) {
                            switch (value) {
                              case 'edit':
                                _showEditTeamDialog(team);
                                break;
                              case 'members':
                                _showTeamMembersDialog(team);
                                break;
                              case 'delete':
                                _showDeleteConfirmationDialog(team);
                                break;
                            }
                          },
                          itemBuilder: (context) => [
                            const PopupMenuItem(
                              value: 'edit',
                              child: Row(
                                children: [
                                  Icon(Icons.edit, size: 20),
                                  SizedBox(width: 8),
                                  Text('Edit Team'),
                                ],
                              ),
                            ),
                            const PopupMenuItem(
                              value: 'members',
                              child: Row(
                                children: [
                                  Icon(Icons.people, size: 20),
                                  SizedBox(width: 8),
                                  Text('View Members'),
                                ],
                              ),
                            ),
                            const PopupMenuItem(
                              value: 'delete',
                              child: Row(
                                children: [
                                  Icon(Icons.delete, size: 20, color: Colors.red),
                                  SizedBox(width: 8),
                                  Text('Delete Team', style: TextStyle(color: Colors.red)),
                                ],
                              ),
                            ),
                          ],
                        ),
                        isThreeLine: true,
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
  
  Widget _buildTeamStats(String teamId) {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collection('submissions')
          .where('teamId', isEqualTo: teamId)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Text('Loading stats...');
        }
        
        final submissions = snapshot.data!.docs;
        final totalScore = submissions.fold<int>(0, (sum, doc) {
          final data = doc.data() as Map<String, dynamic>;
          return sum + (data['score'] as int? ?? 0);
        });
        
        return Row(
          children: [
            Icon(Icons.emoji_events, size: 16, color: Colors.orange.shade600),
            const SizedBox(width: 4),
            Text('Score: $totalScore'),
            const SizedBox(width: 16),
            Icon(Icons.quiz, size: 16, color: Colors.blue.shade600),
            const SizedBox(width: 4),
            Text('Submissions: ${submissions.length}'),
          ],
        );
      },
    );
  }
  
  void _showCreateTeamDialog() {
    final nameController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Create New Team'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Team Name',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter a team name';
                  }
                  return null;
                },
                autofocus: true,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (formKey.currentState!.validate()) {
                try {
                  await _firestore.collection('teams').add({
                    'name': nameController.text.trim(),
                    'members': [],
                    'createdAt': FieldValue.serverTimestamp(),
                    'createdBy': _authService.currentUserId,
                  });
                  
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Team created successfully')),
                  );
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error creating team: $e')),
                  );
                }
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }
  
  void _showEditTeamDialog(Team team) {
    final nameController = TextEditingController(text: team.name);
    final formKey = GlobalKey<FormState>();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Team'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Team Name',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter a team name';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (formKey.currentState!.validate()) {
                try {
                  await _firestore.collection('teams').doc(team.id).update({
                    'name': nameController.text.trim(),
                  });
                  
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Team updated successfully')),
                  );
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error updating team: $e')),
                  );
                }
              }
            },
            child: const Text('Update'),
          ),
        ],
      ),
    );
  }
  
  void _showTeamMembersDialog(Team team) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${team.name} Members'),
        content: SizedBox(
          width: double.maxFinite,
          child: team.members.isEmpty
              ? const Text('No members in this team')
              : ListView.builder(
                  shrinkWrap: true,
                  itemCount: team.members.length,
                  itemBuilder: (context, index) {
                    final memberId = team.members[index];
                    return FutureBuilder<DocumentSnapshot>(
                      future: _firestore.collection('users').doc(memberId).get(),
                      builder: (context, snapshot) {
                        if (!snapshot.hasData) {
                          return const ListTile(title: Text('Loading...'));
                        }
                        
                        final userData = snapshot.data!.data() as Map<String, dynamic>?;
                        final memberName = userData?['name'] ?? 'Unknown User';
                        final memberEmail = userData?['email'] ?? '';
                        
                        return ListTile(
                          leading: CircleAvatar(
                            child: Text(memberName.isNotEmpty ? memberName[0].toUpperCase() : 'U'),
                          ),
                          title: Text(memberName),
                          subtitle: Text(memberEmail),
                          trailing: IconButton(
                            icon: const Icon(Icons.remove_circle, color: Colors.red),
                            onPressed: () => _removeMemberFromTeam(team.id, memberId),
                          ),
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
  
  void _showDeleteConfirmationDialog(Team team) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Team'),
        content: Text('Are you sure you want to delete "${team.name}"? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              try {
                await _firestore.collection('teams').doc(team.id).delete();
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Team deleted successfully')),
                );
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Error deleting team: $e')),
                );
              }
            },
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
  
  Future<void> _removeMemberFromTeam(String teamId, String memberId) async {
    try {
      await _firestore.collection('teams').doc(teamId).update({
        'members': FieldValue.arrayRemove([memberId]),
      });
      
      // Also update user's teamId
      await _firestore.collection('users').doc(memberId).update({
        'teamId': null,
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Member removed successfully')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error removing member: $e')),
      );
    }
  }
  
  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
  
  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}
