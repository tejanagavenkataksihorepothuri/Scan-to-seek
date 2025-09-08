import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../models/user_model.dart';
import '../../../services/auth_service.dart';
import '../../widgets/common/custom_text_field.dart';
import '../../widgets/common/custom_button.dart';
import '../../widgets/common/loading_overlay.dart';

class ManageCoordinatorsPage extends StatefulWidget {
  const ManageCoordinatorsPage({super.key});

  @override
  State<ManageCoordinatorsPage> createState() => _ManageCoordinatorsPageState();
}

class _ManageCoordinatorsPageState extends State<ManageCoordinatorsPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AuthService _authService = AuthService();
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Coordinators'),
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => _showCreateCoordinatorDialog(),
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _firestore
            .collection('users')
            .where('role', isEqualTo: 'coordinator')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.people_outline,
                    size: 64,
                    color: Colors.grey,
                  ),
                  SizedBox(height: 16),
                  Text(
                    'No coordinators found',
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.grey,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Tap + to create a new coordinator',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey,
                    ),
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
              final coordinator = UserModel.fromFirestore(doc);
              return _buildCoordinatorCard(coordinator);
            },
          );
        },
      ),
    );
  }
  
  Widget _buildCoordinatorCard(UserModel coordinator) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: coordinator.isActive
                      ? Colors.green
                      : Colors.red,
                  child: Text(
                    coordinator.name.isNotEmpty
                        ? coordinator.name[0].toUpperCase()
                        : 'C',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        coordinator.name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        coordinator.email,
                        style: const TextStyle(
                          fontSize: 14,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (value) => _handleCoordinatorAction(value, coordinator),
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      value: coordinator.isActive ? 'deactivate' : 'activate',
                      child: Text(coordinator.isActive ? 'Deactivate' : 'Activate'),
                    ),
                    const PopupMenuItem(
                      value: 'edit',
                      child: Text('Edit'),
                    ),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Text('Delete'),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _buildInfoChip(
                  'Status',
                  coordinator.isActive ? 'Active' : 'Inactive',
                  coordinator.isActive ? Colors.green : Colors.red,
                ),
                const SizedBox(width: 8),
                _buildInfoChip(
                  'Organization',
                  coordinator.organization ?? 'N/A',
                  Colors.blue,
                ),
              ],
            ),
            if (coordinator.createdAt != null) ...[
              const SizedBox(height: 8),
              Text(
                'Created: ${_formatDate(coordinator.createdAt!)}',
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
  
  Widget _buildInfoChip(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(
        '$label: $value',
        style: TextStyle(
          fontSize: 12,
          color: color,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
  
  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
  
  void _handleCoordinatorAction(String action, UserModel coordinator) async {
    switch (action) {
      case 'activate':
      case 'deactivate':
        await _toggleCoordinatorStatus(coordinator);
        break;
      case 'edit':
        _showEditCoordinatorDialog(coordinator);
        break;
      case 'delete':
        _showDeleteConfirmationDialog(coordinator);
        break;
    }
  }
  
  Future<void> _toggleCoordinatorStatus(UserModel coordinator) async {
    try {
      await _firestore.collection('users').doc(coordinator.uid).update({
        'isActive': !coordinator.isActive,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${coordinator.name} ${coordinator.isActive ? 'deactivated' : 'activated'} successfully',
          ),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error updating coordinator: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
  
  void _showCreateCoordinatorDialog() {
    showDialog(
      context: context,
      builder: (context) => _CreateCoordinatorDialog(authService: _authService),
    );
  }
  
  void _showEditCoordinatorDialog(UserModel coordinator) {
    showDialog(
      context: context,
      builder: (context) => _EditCoordinatorDialog(
        coordinator: coordinator,
        firestore: _firestore,
      ),
    );
  }
  
  void _showDeleteConfirmationDialog(UserModel coordinator) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Coordinator'),
        content: Text(
          'Are you sure you want to delete ${coordinator.name}? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await _deleteCoordinator(coordinator);
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
  
  Future<void> _deleteCoordinator(UserModel coordinator) async {
    try {
      // Delete from Firestore
      await _firestore.collection('users').doc(coordinator.uid).delete();
      
      // Note: In a real app, you'd also need to delete the Firebase Auth user
      // This requires admin SDK or Cloud Functions
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${coordinator.name} deleted successfully'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error deleting coordinator: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}

class _CreateCoordinatorDialog extends StatefulWidget {
  final AuthService authService;
  
  const _CreateCoordinatorDialog({required this.authService});

  @override
  State<_CreateCoordinatorDialog> createState() => _CreateCoordinatorDialogState();
}

class _CreateCoordinatorDialogState extends State<_CreateCoordinatorDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _organizationController = TextEditingController();
  bool _isLoading = false;
  
  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Create Coordinator'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CustomTextField(
                controller: _nameController,
                label: 'Full Name',
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Name is required';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              CustomTextField(
                controller: _emailController,
                label: 'Email',
                keyboardType: TextInputType.emailAddress,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Email is required';
                  }
                  if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value)) {
                    return 'Enter a valid email';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              CustomTextField(
                controller: _passwordController,
                label: 'Password',
                obscureText: true,
                validator: (value) {
                  if (value == null || value.length < 6) {
                    return 'Password must be at least 6 characters';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              CustomTextField(
                controller: _organizationController,
                label: 'Organization (Optional)',
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isLoading ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        LoadingOverlay(
          isLoading: _isLoading,
          child: CustomButton(
            text: 'Create',
            onPressed: _isLoading ? null : _createCoordinator,
          ),
        ),
      ],
    );
  }
  
  Future<void> _createCoordinator() async {
    if (!_formKey.currentState!.validate()) return;
    
    setState(() => _isLoading = true);
    
    try {
      await widget.authService.createCoordinator(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        displayName: _nameController.text.trim(),
      );
      
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Coordinator created successfully'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error creating coordinator: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }
  
  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _organizationController.dispose();
    super.dispose();
  }
}

class _EditCoordinatorDialog extends StatefulWidget {
  final UserModel coordinator;
  final FirebaseFirestore firestore;
  
  const _EditCoordinatorDialog({
    required this.coordinator,
    required this.firestore,
  });

  @override
  State<_EditCoordinatorDialog> createState() => _EditCoordinatorDialogState();
}

class _EditCoordinatorDialogState extends State<_EditCoordinatorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _organizationController;
  bool _isLoading = false;
  
  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.coordinator.name);
    _organizationController = TextEditingController(text: widget.coordinator.organization ?? '');
  }
  
  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit Coordinator'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CustomTextField(
              controller: _nameController,
              label: 'Full Name',
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Name is required';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            CustomTextField(
              controller: _organizationController,
              label: 'Organization (Optional)',
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isLoading ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        LoadingOverlay(
          isLoading: _isLoading,
          child: CustomButton(
            text: 'Update',
            onPressed: _isLoading ? null : _updateCoordinator,
          ),
        ),
      ],
    );
  }
  
  Future<void> _updateCoordinator() async {
    if (!_formKey.currentState!.validate()) return;
    
    setState(() => _isLoading = true);
    
    try {
      await widget.firestore.collection('users').doc(widget.coordinator.uid).update({
        'name': _nameController.text.trim(),
        'organization': _organizationController.text.trim().isEmpty
            ? null
            : _organizationController.text.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Coordinator updated successfully'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error updating coordinator: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }
  
  @override
  void dispose() {
    _nameController.dispose();
    _organizationController.dispose();
    super.dispose();
  }
}
