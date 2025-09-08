import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/constants.dart';
import '../../../services/auth_service.dart';
import '../../../models/question.dart';

class QuestionInterfacePage extends StatefulWidget {
  final String questionId;
  final String? huntId;
  
  const QuestionInterfacePage({
    super.key,
    required this.questionId,
    this.huntId,
  });

  @override
  State<QuestionInterfacePage> createState() => _QuestionInterfacePageState();
}

class _QuestionInterfacePageState extends State<QuestionInterfacePage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AuthService _authService = AuthService();
  final TextEditingController _answerController = TextEditingController();
  final PageController _pageController = PageController();
  
  Question? _question;
  bool _isLoading = true;
  bool _isSubmitting = false;
  String? _selectedOption;
  List<String> _multiSelectAnswers = [];
  String _codeAnswer = '';
  int _currentHintIndex = 0;
  bool _showHints = false;
  bool _hasSubmitted = false;
  Map<String, dynamic>? _submissionResult;

  @override
  void initState() {
    super.initState();
    _loadQuestion();
  }

  Future<void> _loadQuestion() async {
    try {
      final doc = await _firestore.collection('questions').doc(widget.questionId).get();
      if (doc.exists) {
        setState(() {
          _question = Question.fromFirestore(doc, null);
          _isLoading = false;
        });
        
        // Check if already submitted
        await _checkExistingSubmission();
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
        SnackBar(content: Text('Error loading question: $e')),
      );
    }
  }
  
  Future<void> _checkExistingSubmission() async {
    try {
      final submission = await _firestore
          .collection('submissions')
          .where('questionId', isEqualTo: widget.questionId)
          .where('teamId', isEqualTo: _authService.currentUser?.uid)
          .limit(1)
          .get();
      
      if (submission.docs.isNotEmpty) {
        setState(() {
          _hasSubmitted = true;
          _submissionResult = submission.docs.first.data();
        });
      }
    } catch (e) {
      print('Error checking submission: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Loading Question...'),
          backgroundColor: const Color(AppConstants.primaryBlue),
          foregroundColor: Colors.white,
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_question == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Question Not Found'),
          backgroundColor: const Color(AppConstants.primaryBlue),
          foregroundColor: Colors.white,
        ),
        body: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error, size: 64, color: Colors.grey),
              SizedBox(height: 16),
              Text(
                'Question not found',
                style: TextStyle(fontSize: 18, color: Colors.grey),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Question ${_question!.order ?? 1}'),
        backgroundColor: const Color(AppConstants.primaryBlue),
        foregroundColor: Colors.white,
        actions: [
          if (_question!.hints?.isNotEmpty == true)
            IconButton(
              icon: Icon(_showHints ? Icons.lightbulb : Icons.lightbulb_outline),
              onPressed: () {
                setState(() {
                  _showHints = !_showHints;
                });
              },
            ),
          IconButton(
            icon: const Icon(Icons.timer),
            onPressed: _showTimerDialog,
          ),
        ],
      ),
      body: _hasSubmitted ? _buildSubmissionResult() : _buildQuestionInterface(),
      bottomNavigationBar: _hasSubmitted ? null : _buildBottomBar(),
    );
  }
  
  Widget _buildQuestionInterface() {
    return PageView(
      controller: _pageController,
      children: [
        _buildQuestionPage(),
        if (_showHints && _question!.hints?.isNotEmpty == true) _buildHintsPage(),
      ],
    );
  }
  
  Widget _buildQuestionPage() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Question Header
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        _getQuestionTypeIcon(_question!.type),
                        color: Colors.blue.shade600,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _question!.type.name.toUpperCase(),
                        style: TextStyle(
                          color: Colors.blue.shade600,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.orange.shade100,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${_question!.points} pts',
                          style: TextStyle(
                            color: Colors.orange.shade700,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _question!.title,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _question!.description ?? '',
                    style: const TextStyle(fontSize: 16),
                  ),
                ],
              ),
            ),
          ),
          
          const SizedBox(height: 16),
          
          // Question Image
          if (_question!.imageUrl != null && _question!.imageUrl!.isNotEmpty)
            Card(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  _question!.imageUrl!,
                  width: double.infinity,
                  height: 200,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      height: 200,
                      color: Colors.grey.shade200,
                      child: const Center(
                        child: Icon(Icons.broken_image, size: 50, color: Colors.grey),
                      ),
                    );
                  },
                ),
              ),
            ),
          
          const SizedBox(height: 16),
          
          // Answer Input Section
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Your Answer',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildAnswerInput(),
                ],
              ),
            ),
          ),
          
          const SizedBox(height: 16),
          
          // Additional Information
          if (_question!.difficulty != null) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const Icon(Icons.info, color: Colors.blue),
                    const SizedBox(width: 8),
                    Text(
                      'Difficulty: ${_question!.difficulty}',
                      style: const TextStyle(fontWeight: FontWeight.w500),
                    ),
                    const Spacer(),
                    if (_question!.timeLimit != null)
                      Text(
                        'Time Limit: ${_question!.timeLimit}s',
                        style: TextStyle(color: Colors.orange.shade700),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ],
      ),
    );
  }
  
  Widget _buildHintsPage() {
    final hints = _question!.hints ?? [];
    
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.lightbulb, color: Colors.yellow.shade700),
                      const SizedBox(width: 8),
                      const Text(
                        'Hints',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Use hints wisely - they may affect your score!',
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            ),
          ),
          
          const SizedBox(height: 16),
          
          for (int i = 0; i < hints.length; i++)
            Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: ExpansionTile(
                leading: CircleAvatar(
                  backgroundColor: i <= _currentHintIndex ? Colors.yellow.shade700 : Colors.grey.shade300,
                  child: Text(
                    '${i + 1}',
                    style: TextStyle(
                      color: i <= _currentHintIndex ? Colors.white : Colors.grey,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                title: Text('Hint ${i + 1}'),
                subtitle: i <= _currentHintIndex
                    ? null
                    : const Text('Unlock by revealing previous hints'),
                children: [
                  if (i <= _currentHintIndex)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(hints[i]),
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: ElevatedButton(
                        onPressed: () {
                          setState(() {
                            _currentHintIndex = i;
                          });
                        },
                        child: const Text('Reveal Hint'),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
  
  Widget _buildSubmissionResult() {
    final isCorrect = _submissionResult?['isCorrect'] ?? false;
    final score = _submissionResult?['score'] ?? 0;
    final maxScore = _submissionResult?['maxScore'] ?? _question!.points;
    
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Card(
            color: isCorrect ? Colors.green.shade50 : Colors.red.shade50,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Icon(
                    isCorrect ? Icons.check_circle : Icons.cancel,
                    size: 64,
                    color: isCorrect ? Colors.green : Colors.red,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    isCorrect ? 'Correct!' : 'Incorrect',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: isCorrect ? Colors.green : Colors.red,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Score: $score / $maxScore points',
                    style: const TextStyle(fontSize: 18),
                  ),
                  if (_submissionResult?['feedback'] != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      _submissionResult!['feedback'],
                      style: const TextStyle(fontSize: 16),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ],
              ),
            ),
          ),
          
          const SizedBox(height: 24),
          
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Question Summary',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text('Question: ${_question!.title}'),
                  const SizedBox(height: 8),
                  Text('Your Answer: ${_submissionResult?['submittedAnswer'] ?? 'N/A'}'),
                  if (_submissionResult?['correctAnswer'] != null) ...[
                    const SizedBox(height: 8),
                    Text('Correct Answer: ${_submissionResult!['correctAnswer']}'),
                  ],
                  const SizedBox(height: 8),
                  Text('Submitted: ${_formatTimestamp(_submissionResult?['submittedAt'])}'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildAnswerInput() {
    switch (_question!.type) {
      case QuestionType.mcq:
      case QuestionType.multipleChoice:
        return _buildMultipleChoiceInput();
      case QuestionType.boolean:
        return _buildTrueFalseInput();
      case QuestionType.text:
      case QuestionType.textInput:
        return _buildShortAnswerInput();
      case QuestionType.coding:
      case QuestionType.code:
        return _buildCodingInput();
      case QuestionType.image:
        return _buildImageAnswerInput();
      case QuestionType.location:
        return _buildLocationInput();
      default:
        return _buildShortAnswerInput();
    }
  }
  
  Widget _buildMultipleChoiceInput() {
    return Column(
      children: (_question!.options ?? []).map((option) {
        return RadioListTile<String>(
          title: Text(option),
          value: option,
          groupValue: _selectedOption,
          onChanged: (value) {
            setState(() {
              _selectedOption = value;
            });
          },
        );
      }).toList(),
    );
  }
  
  Widget _buildTrueFalseInput() {
    return Column(
      children: [
        RadioListTile<String>(
          title: const Text('True'),
          value: 'true',
          groupValue: _selectedOption,
          onChanged: (value) {
            setState(() {
              _selectedOption = value;
            });
          },
        ),
        RadioListTile<String>(
          title: const Text('False'),
          value: 'false',
          groupValue: _selectedOption,
          onChanged: (value) {
            setState(() {
              _selectedOption = value;
            });
          },
        ),
      ],
    );
  }
  
  Widget _buildShortAnswerInput() {
    return TextField(
      controller: _answerController,
      decoration: const InputDecoration(
        hintText: 'Enter your answer...',
        border: OutlineInputBorder(),
      ),
      maxLines: 1,
    );
  }
  
  Widget _buildLongAnswerInput() {
    return TextField(
      controller: _answerController,
      decoration: const InputDecoration(
        hintText: 'Enter your detailed answer...',
        border: OutlineInputBorder(),
      ),
      maxLines: 5,
    );
  }
  
  Widget _buildCodingInput() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Write your code:',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey),
            borderRadius: BorderRadius.circular(8),
          ),
          child: TextField(
            controller: _answerController,
            decoration: const InputDecoration(
              hintText: '// Write your code here...',
              border: InputBorder.none,
              contentPadding: EdgeInsets.all(12),
            ),
            maxLines: 10,
            style: const TextStyle(fontFamily: 'monospace'),
            onChanged: (value) {
              _codeAnswer = value;
            },
          ),
        ),
        const SizedBox(height: 8),
        if (_question!.language != null)
          Text(
            'Language: ${_question!.language}',
            style: const TextStyle(color: Colors.grey),
          ),
      ],
    );
  }
  
  Widget _buildMultiSelectInput() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Select all that apply:',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        ...(_question!.options ?? []).map((option) {
          return CheckboxListTile(
            title: Text(option),
            value: _multiSelectAnswers.contains(option),
            onChanged: (checked) {
              setState(() {
                if (checked == true) {
                  _multiSelectAnswers.add(option);
                } else {
                  _multiSelectAnswers.remove(option);
                }
              });
            },
          );
        }).toList(),
      ],
    );
  }
  
  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.3),
            spreadRadius: 1,
            blurRadius: 5,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: Row(
        children: [
          if (_showHints && _question!.hints?.isNotEmpty == true)
            IconButton(
              onPressed: () {
                _pageController.animateToPage(
                  1,
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeInOut,
                );
              },
              icon: const Icon(Icons.lightbulb),
            ),
          const Spacer(),
          ElevatedButton.icon(
            onPressed: _isSubmitting ? null : _submitAnswer,
            icon: _isSubmitting
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.send),
            label: Text(_isSubmitting ? 'Submitting...' : 'Submit Answer'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(AppConstants.primaryBlue),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }
  
  Future<void> _submitAnswer() async {
    String answer = '';
    
    switch (_question!.type) {
      case QuestionType.mcq:
      case QuestionType.multipleChoice:
      case QuestionType.boolean:
        answer = _selectedOption ?? '';
        break;
      case QuestionType.text:
      case QuestionType.textInput:
      case QuestionType.coding:
      case QuestionType.code:
      case QuestionType.image:
      case QuestionType.location:
        answer = _answerController.text.trim();
        break;
    }
    
    if (answer.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please provide an answer before submitting')),
      );
      return;
    }
    
    setState(() {
      _isSubmitting = true;
    });
    
    try {
      // Calculate score based on answer correctness
      final isCorrect = _checkAnswer(answer);
      final score = isCorrect ? _question!.points : 0;
      final hintsUsed = _currentHintIndex + 1;
      final finalScore = isCorrect ? (score * (1 - (hintsUsed * 0.1))).round() : 0;
      
      await _firestore.collection('submissions').add({
        'questionId': widget.questionId,
        'huntId': widget.huntId,
        'teamId': _authService.currentUser?.uid,
        'submittedAnswer': answer,
        'isCorrect': isCorrect,
        'score': finalScore,
        'maxScore': _question!.points,
        'hintsUsed': hintsUsed,
        'submittedAt': FieldValue.serverTimestamp(),
        'questionTitle': _question!.title,
        'correctAnswer': _question!.correctAnswer,
        'feedback': isCorrect ? 'Well done!' : 'Keep trying!',
      });
      
      setState(() {
        _hasSubmitted = true;
        _submissionResult = {
          'isCorrect': isCorrect,
          'score': finalScore,
          'maxScore': _question!.points,
          'submittedAnswer': answer,
          'correctAnswer': _question!.correctAnswer,
          'feedback': isCorrect ? 'Well done!' : 'Keep trying!',
          'submittedAt': Timestamp.now(),
        };
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isCorrect ? 'Correct answer!' : 'Incorrect answer'),
          backgroundColor: isCorrect ? Colors.green : Colors.red,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error submitting answer: $e')),
      );
    } finally {
      setState(() {
        _isSubmitting = false;
      });
    }
  }
  
  bool _checkAnswer(String userAnswer) {
    final correctAnswer = _question!.correctAnswer?.toLowerCase().trim() ?? '';
    final answer = userAnswer.toLowerCase().trim();
    
    switch (_question!.type) {
      case QuestionType.mcq:
      case QuestionType.multipleChoice:
      case QuestionType.boolean:
      case QuestionType.text:
      case QuestionType.textInput:
        return answer == correctAnswer;
      case QuestionType.coding:
      case QuestionType.code:
        // For coding questions, we'd typically run tests
        // For now, just do a simple string comparison
        return answer.contains(correctAnswer) || correctAnswer.contains(answer);
      case QuestionType.image:
      case QuestionType.location:
        // For image and location questions, we'd typically use more sophisticated matching
        return answer.contains(correctAnswer) || correctAnswer.contains(answer);
      default:
        return false;
    }
  }
  
  void _showTimerDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Question Timer'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_question!.timeLimit != null) ...[
              Text('Time Limit: ${_question!.timeLimit} seconds'),
              const SizedBox(height: 8),
              const Text('Timer would be implemented here'),
            ] else
              const Text('No time limit for this question'),
          ],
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
  
  IconData _getQuestionTypeIcon(QuestionType type) {
    switch (type) {
      case QuestionType.mcq:
      case QuestionType.multipleChoice:
        return Icons.radio_button_checked;
      case QuestionType.boolean:
        return Icons.toggle_on;
      case QuestionType.text:
      case QuestionType.textInput:
        return Icons.short_text;
      case QuestionType.coding:
      case QuestionType.code:
        return Icons.code;
      case QuestionType.image:
        return Icons.image;
      case QuestionType.location:
        return Icons.location_on;
      default:
        return Icons.help;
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

  Widget _buildImageAnswerInput() {
    return Column(
      children: [
        if (_question!.imageUrl != null)
          Container(
            margin: const EdgeInsets.only(bottom: 16),
            child: Image.network(_question!.imageUrl!),
          ),
        TextField(
          controller: _answerController,
          decoration: const InputDecoration(
            hintText: 'Enter your answer...',
            border: OutlineInputBorder(),
          ),
          maxLines: 3,
        ),
      ],
    );
  }

  Widget _buildLocationInput() {
    return Column(
      children: [
        TextField(
          controller: _answerController,
          decoration: const InputDecoration(
            hintText: 'Enter location coordinates or description...',
            border: OutlineInputBorder(),
          ),
          maxLines: 2,
        ),
        const SizedBox(height: 10),
        ElevatedButton.icon(
          onPressed: () {
            // TODO: Implement location picker
          },
          icon: const Icon(Icons.location_on),
          label: const Text('Use Current Location'),
        ),
      ],
    );
  }
  
  @override
  void dispose() {
    _answerController.dispose();
    _pageController.dispose();
    super.dispose();
  }
}
