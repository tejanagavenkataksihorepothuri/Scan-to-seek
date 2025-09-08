import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../models/treasure_hunt.dart';
import '../../../models/question.dart';
import '../../../services/auth_service.dart';
import '../../widgets/common/custom_text_field.dart';
import '../../widgets/common/custom_button.dart';
import '../../widgets/common/loading_overlay.dart';

class CreateHuntPage extends StatefulWidget {
  const CreateHuntPage({super.key});

  @override
  State<CreateHuntPage> createState() => _CreateHuntPageState();
}

class _CreateHuntPageState extends State<CreateHuntPage> {
  final _formKey = GlobalKey<FormState>();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AuthService _authService = AuthService();
  
  // Form controllers
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _durationController = TextEditingController();
  
  // State variables
  bool _isLoading = false;
  List<String> _selectedQuestionIds = [];
  List<Question> _availableQuestions = [];
  DateTime? _startDate;
  DateTime? _endDate;
  TimeOfDay? _startTime;
  TimeOfDay? _endTime;
  
  @override
  void initState() {
    super.initState();
    _loadAvailableQuestions();
  }
  
  Future<void> _loadAvailableQuestions() async {
    try {
      final currentUser = await _authService.getUserData(_authService.currentUserId!);
      final questionsSnapshot = await _firestore
          .collection('questions')
          .where('createdBy', isEqualTo: currentUser!.uid)
          .get();
      
      setState(() {
        _availableQuestions = questionsSnapshot.docs
            .map((doc) => Question.fromFirestore(doc, null))
            .toList();
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error loading questions: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Treasure Hunt'),
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Colors.white,
      ),
      body: LoadingOverlay(
        isLoading: _isLoading,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Basic Information
                Card(
                  elevation: 2,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Basic Information',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 16),
                        CustomTextField(
                          controller: _titleController,
                          label: 'Hunt Title',
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Title is required';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        CustomTextField(
                          controller: _descriptionController,
                          label: 'Description',
                          maxLines: 3,
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Description is required';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        CustomTextField(
                          controller: _durationController,
                          label: 'Duration (in minutes)',
                          keyboardType: TextInputType.number,
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Duration is required';
                            }
                            final duration = int.tryParse(value);
                            if (duration == null || duration <= 0) {
                              return 'Enter a valid duration';
                            }
                            return null;
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                
                const SizedBox(height: 16),
                
                // Schedule
                Card(
                  elevation: 2,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Schedule',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 16),
                        
                        // Start Date & Time
                        Row(
                          children: [
                            Expanded(
                              child: ListTile(
                                leading: const Icon(Icons.calendar_today),
                                title: Text(_startDate != null 
                                    ? '${_startDate!.day}/${_startDate!.month}/${_startDate!.year}'
                                    : 'Select Start Date'),
                                onTap: () async {
                                  final date = await showDatePicker(
                                    context: context,
                                    initialDate: DateTime.now(),
                                    firstDate: DateTime.now(),
                                    lastDate: DateTime.now().add(const Duration(days: 365)),
                                  );
                                  if (date != null) {
                                    setState(() => _startDate = date);
                                  }
                                },
                              ),
                            ),
                            Expanded(
                              child: ListTile(
                                leading: const Icon(Icons.access_time),
                                title: Text(_startTime != null 
                                    ? _startTime!.format(context)
                                    : 'Select Start Time'),
                                onTap: () async {
                                  final time = await showTimePicker(
                                    context: context,
                                    initialTime: TimeOfDay.now(),
                                  );
                                  if (time != null) {
                                    setState(() => _startTime = time);
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                        
                        // End Date & Time
                        Row(
                          children: [
                            Expanded(
                              child: ListTile(
                                leading: const Icon(Icons.calendar_today),
                                title: Text(_endDate != null 
                                    ? '${_endDate!.day}/${_endDate!.month}/${_endDate!.year}'
                                    : 'Select End Date'),
                                onTap: () async {
                                  final date = await showDatePicker(
                                    context: context,
                                    initialDate: _startDate ?? DateTime.now(),
                                    firstDate: _startDate ?? DateTime.now(),
                                    lastDate: DateTime.now().add(const Duration(days: 365)),
                                  );
                                  if (date != null) {
                                    setState(() => _endDate = date);
                                  }
                                },
                              ),
                            ),
                            Expanded(
                              child: ListTile(
                                leading: const Icon(Icons.access_time),
                                title: Text(_endTime != null 
                                    ? _endTime!.format(context)
                                    : 'Select End Time'),
                                onTap: () async {
                                  final time = await showTimePicker(
                                    context: context,
                                    initialTime: _startTime ?? TimeOfDay.now(),
                                  );
                                  if (time != null) {
                                    setState(() => _endTime = time);
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                
                const SizedBox(height: 16),
                
                // Questions Selection
                Card(
                  elevation: 2,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Text(
                              'Questions',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const Spacer(),
                            TextButton.icon(
                              onPressed: () => Navigator.pushNamed(context, '/coordinator/create-question'),
                              icon: const Icon(Icons.add),
                              label: const Text('Create Question'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        
                        if (_availableQuestions.isEmpty)
                          Center(
                            child: Column(
                              children: [
                                const Icon(Icons.quiz_outlined, size: 64, color: Colors.grey),
                                const SizedBox(height: 8),
                                const Text('No questions available'),
                                const SizedBox(height: 8),
                                ElevatedButton.icon(
                                  onPressed: () => Navigator.pushNamed(context, '/coordinator/create-question'),
                                  icon: const Icon(Icons.add),
                                  label: const Text('Create Your First Question'),
                                ),
                              ],
                            ),
                          )
                        else
                          Column(
                            children: [
                              Text(
                                'Selected ${_selectedQuestionIds.length} of ${_availableQuestions.length} questions',
                                style: const TextStyle(color: Colors.grey),
                              ),
                              const SizedBox(height: 12),
                              ListView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: _availableQuestions.length,
                                itemBuilder: (context, index) {
                                  final question = _availableQuestions[index];
                                  final isSelected = _selectedQuestionIds.contains(question.id);
                                  
                                  return CheckboxListTile(
                                    value: isSelected,
                                    onChanged: (value) {
                                      setState(() {
                                        if (value == true) {
                                          _selectedQuestionIds.add(question.id);
                                        } else {
                                          _selectedQuestionIds.remove(question.id);
                                        }
                                      });
                                    },
                                    title: Text(question.title),
                                    subtitle: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(question.description ?? ''),
                                        const SizedBox(height: 4),
                                        Row(
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                              decoration: BoxDecoration(
                                                color: _getQuestionTypeColor(question.type).withOpacity(0.1),
                                                borderRadius: BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                _getQuestionTypeText(question.type),
                                                style: TextStyle(
                                                  fontSize: 10,
                                                  color: _getQuestionTypeColor(question.type),
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              '${question.points} pts',
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color: Colors.green,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                    isThreeLine: true,
                                  );
                                },
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
                
                const SizedBox(height: 24),
                
                // Create Button
                SizedBox(
                  width: double.infinity,
                  child: CustomButton(
                    text: 'Create Treasure Hunt',
                    onPressed: _isLoading ? null : _createHunt,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
  
  Color _getQuestionTypeColor(QuestionType type) {
    switch (type) {
      case QuestionType.multipleChoice:
        return Colors.blue;
      case QuestionType.textInput:
        return Colors.green;
      case QuestionType.location:
        return Colors.orange;
      case QuestionType.coding:
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }
  
  String _getQuestionTypeText(QuestionType type) {
    switch (type) {
      case QuestionType.multipleChoice:
        return 'MCQ';
      case QuestionType.textInput:
        return 'Text';
      case QuestionType.location:
        return 'Location';
      case QuestionType.coding:
        return 'Code';
      default:
        return 'Unknown';
    }
  }
  
  Future<void> _createHunt() async {
    if (!_formKey.currentState!.validate()) return;
    
    if (_selectedQuestionIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one question'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    
    if (_startDate == null || _startTime == null || _endDate == null || _endTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please set start and end date/time'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    
    setState(() => _isLoading = true);
    
    try {
      final currentUser = await _authService.getUserData(_authService.currentUserId!);
      
      final startDateTime = DateTime(
        _startDate!.year,
        _startDate!.month,
        _startDate!.day,
        _startTime!.hour,
        _startTime!.minute,
      );
      
      final endDateTime = DateTime(
        _endDate!.year,
        _endDate!.month,
        _endDate!.day,
        _endTime!.hour,
        _endTime!.minute,
      );
      
      if (endDateTime.isBefore(startDateTime)) {
        throw Exception('End date/time must be after start date/time');
      }
      
      final hunt = TreasureHunt(
        id: '', // Will be set by Firestore
        eventId: '', // Default event ID
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        questions: [], // Convert question IDs to Question objects later
        totalTimeLimit: int.parse(_durationController.text),
        maxScore: _selectedQuestionIds.length * 100, // Default scoring
        isActive: false, // Start inactive, coordinator can activate later
        createdBy: currentUser!.uid,
        createdAt: DateTime.now(),
      );
      
      // Save to Firestore
      final docRef = await _firestore.collection('treasure_hunts').add(hunt.toFirestore());
      
      // Log activity
      await _firestore.collection('activities').add({
        'type': 'hunt_created',
        'description': '${currentUser.name} created treasure hunt "${hunt.title}"',
        'userId': currentUser.uid,
        'huntId': docRef.id,
        'timestamp': FieldValue.serverTimestamp(),
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Treasure hunt created successfully!'),
          backgroundColor: Colors.green,
        ),
      );
      
      Navigator.pop(context);
      
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error creating hunt: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }
  
  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _durationController.dispose();
    super.dispose();
  }
}
