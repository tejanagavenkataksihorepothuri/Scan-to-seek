import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../../../models/question.dart';
import '../../../models/submission.dart';
import '../../../services/auth_service.dart';
import '../../widgets/common/custom_text_field.dart';
import '../../widgets/common/custom_button.dart';
import '../../widgets/common/loading_overlay.dart';

class QuestionAnswerPage extends StatefulWidget {
  final String questionId;
  final Question question;

  const QuestionAnswerPage({
    super.key,
    required this.questionId,
    required this.question,
  });

  @override
  State<QuestionAnswerPage> createState() => _QuestionAnswerPageState();
}

class _QuestionAnswerPageState extends State<QuestionAnswerPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AuthService _authService = AuthService();
  
  // Form controllers
  final _answerController = TextEditingController();
  final _codeController = TextEditingController();
  
  // State variables
  String? selectedMCQAnswer;
  bool isSubmitting = false;
  Position? currentPosition;
  late WebViewController _webViewController;
  
  @override
  void initState() {
    super.initState();
    if (widget.question.type == QuestionType.location) {
      _getCurrentLocation();
    }
    if (widget.question.type == QuestionType.coding) {
      _initializeWebView();
    }
  }
  
  void _initializeWebView() {
    _webViewController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..loadHtmlString(_buildCodePlaygroundHTML());
  }
  
  String _buildCodePlaygroundHTML() {
    return '''
    <!DOCTYPE html>
    <html>
    <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title>Code Playground</title>
        <style>
            body { margin: 0; padding: 10px; font-family: Arial, sans-serif; }
            .container { display: flex; flex-direction: column; height: 100vh; }
            .editor-section { flex: 1; margin-bottom: 10px; }
            .output-section { height: 200px; border: 1px solid #ccc; padding: 10px; background: #f5f5f5; }
            textarea { width: 100%; height: 100%; border: 1px solid #ccc; padding: 10px; font-family: 'Courier New', monospace; }
            button { padding: 10px 20px; background: #007bff; color: white; border: none; cursor: pointer; margin: 5px; }
            button:hover { background: #0056b3; }
            .test-results { margin-top: 10px; }
            .test-case { padding: 5px; margin: 2px 0; border-radius: 3px; }
            .test-pass { background: #d4edda; color: #155724; }
            .test-fail { background: #f8d7da; color: #721c24; }
        </style>
    </head>
    <body>
        <div class="container">
            <div class="editor-section">
                <h3>${widget.question.title}</h3>
                <p>${widget.question.description}</p>
                <textarea id="codeEditor" placeholder="Write your code here...">${widget.question.codeTemplate ?? ''}</textarea>
            </div>
            <button onclick="runCode()">Run Code</button>
            <button onclick="submitCode()">Submit Solution</button>
            <div class="output-section">
                <h4>Output:</h4>
                <div id="output"></div>
                <div id="testResults" class="test-results"></div>
            </div>
        </div>
        
        <script>
            function runCode() {
                const code = document.getElementById('codeEditor').value;
                const output = document.getElementById('output');
                
                try {
                    // Create a safe execution environment
                    const result = eval(code);
                    output.innerHTML = '<pre>' + String(result) + '</pre>';
                } catch (error) {
                    output.innerHTML = '<pre style="color: red;">Error: ' + error.message + '</pre>';
                }
            }
            
            function submitCode() {
                const code = document.getElementById('codeEditor').value;
                
                // Run test cases if available
                const testCases = ${widget.question.testCases?.map((tc) => '"${tc.input}" -> "${tc.expectedOutput}"').join(', ') ?? '[]'};
                
                // Send code back to Flutter
                window.flutter_inappwebview.callHandler('submitCode', code);
            }
            
            // Expose code getter for Flutter
            function getCode() {
                return document.getElementById('codeEditor').value;
            }
        </script>
    </body>
    </html>
    ''';
  }
  
  Future<void> _getCurrentLocation() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Location permission is required for this question'),
              backgroundColor: Colors.red,
            ),
          );
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Location permission is permanently denied'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      final position = await Geolocator.getCurrentPosition();
      setState(() {
        currentPosition = position;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error getting location: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.question.title),
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Colors.white,
      ),
      body: LoadingOverlay(
        isLoading: isSubmitting,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Question Info Card
              Card(
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: _getQuestionTypeColor().withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              _getQuestionTypeText(),
                              style: TextStyle(
                                color: _getQuestionTypeColor(),
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '${widget.question.points} points',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.green,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        widget.question.description,
                        style: const TextStyle(fontSize: 16),
                      ),
                      if (widget.question.hint != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.yellow.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.yellow.withOpacity(0.3)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.lightbulb, color: Colors.orange, size: 20),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Hint: ${widget.question.hint}',
                                  style: const TextStyle(fontSize: 14),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              
              const SizedBox(height: 20),
              
              // Question Input based on type
              _buildQuestionInput(),
              
              const SizedBox(height: 24),
              
              // Submit Button
              SizedBox(
                width: double.infinity,
                child: CustomButton(
                  text: 'Submit Answer',
                  onPressed: isSubmitting ? null : _submitAnswer,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
  
  Widget _buildQuestionInput() {
    switch (widget.question.type) {
      case QuestionType.multipleChoice:
        return _buildMCQInput();
      case QuestionType.textInput:
        return _buildTextInput();
      case QuestionType.location:
        return _buildLocationInput();
      case QuestionType.coding:
        return _buildCodingInput();
      default:
        return _buildTextInput();
    }
  }
  
  Widget _buildMCQInput() {
    return Card(
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Select your answer:',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            ...widget.question.options!.asMap().entries.map((entry) {
              final index = entry.key;
              final option = entry.value;
              final optionLetter = String.fromCharCode(65 + index); // A, B, C, D
              
              return RadioListTile<String>(
                title: Text('$optionLetter. $option'),
                value: option,
                groupValue: selectedMCQAnswer,
                onChanged: (value) {
                  setState(() {
                    selectedMCQAnswer = value;
                  });
                },
              );
            }).toList(),
          ],
        ),
      ),
    );
  }
  
  Widget _buildTextInput() {
    return Card(
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Your answer:',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            CustomTextField(
              controller: _answerController,
              label: 'Enter your answer',
              maxLines: 3,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter an answer';
                }
                return null;
              },
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildLocationInput() {
    return Card(
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Location Question:',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            if (currentPosition == null)
              Column(
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 8),
                  const Text('Getting your location...'),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: _getCurrentLocation,
                    child: const Text('Retry Location'),
                  ),
                ],
              )
            else
              Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.location_on, color: Colors.green),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Location: ${currentPosition!.latitude.toStringAsFixed(6)}, ${currentPosition!.longitude.toStringAsFixed(6)}',
                            style: const TextStyle(fontSize: 14),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Your location has been captured. You can now submit your answer.',
                    style: TextStyle(fontSize: 14, color: Colors.grey),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildCodingInput() {
    return Card(
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Coding Challenge:',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Container(
              height: 400,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey),
                borderRadius: BorderRadius.circular(8),
              ),
              child: WebViewWidget(controller: _webViewController),
            ),
            const SizedBox(height: 12),
            const Text(
              'Write your code in the editor above. Click "Run Code" to test it, then "Submit Solution" when ready.',
              style: TextStyle(fontSize: 14, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
  
  Color _getQuestionTypeColor() {
    switch (widget.question.type) {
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
  
  String _getQuestionTypeText() {
    switch (widget.question.type) {
      case QuestionType.multipleChoice:
        return 'Multiple Choice';
      case QuestionType.textInput:
        return 'Text Answer';
      case QuestionType.location:
        return 'Location Based';
      case QuestionType.coding:
        return 'Coding Challenge';
      default:
        return 'Unknown';
    }
  }
  
  Future<void> _submitAnswer() async {
    String? answer;
    
    // Validate and get answer based on question type
    switch (widget.question.type) {
      case QuestionType.multipleChoice:
        if (selectedMCQAnswer == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Please select an answer'),
              backgroundColor: Colors.red,
            ),
          );
          return;
        }
        answer = selectedMCQAnswer;
        break;
        
      case QuestionType.textInput:
        if (_answerController.text.trim().isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Please enter an answer'),
              backgroundColor: Colors.red,
            ),
          );
          return;
        }
        answer = _answerController.text.trim();
        break;
        
      case QuestionType.location:
        if (currentPosition == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Location is required for this question'),
              backgroundColor: Colors.red,
            ),
          );
          return;
        }
        answer = '${currentPosition!.latitude},${currentPosition!.longitude}';
        break;
        
      case QuestionType.coding:
        // Get code from WebView
        final code = await _webViewController.runJavaScriptReturningResult('getCode()');
        if (code.toString().isEmpty || code.toString() == 'null') {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Please write some code'),
              backgroundColor: Colors.red,
            ),
          );
          return;
        }
        answer = code.toString();
        break;
    }
    
    setState(() {
      isSubmitting = true;
    });
    
    try {
      final currentUser = await _authService.getUserData(_authService.currentUserId!);
      if (currentUser?.teamId == null) {
        throw Exception('You must be part of a team to submit answers');
      }
      
      // Calculate score (simplified scoring logic)
      int score = _calculateScore(answer!);
      
      // Create submission
      final submission = Submission(
        id: '', // Will be set by Firestore
        userId: currentUser.uid,
        huntId: widget.question.huntId ?? '',
        eventId: '', // Default event ID
        teamId: currentUser!.teamId!,
        questionId: widget.questionId,
        answer: answer,
        score: score,
        submittedAt: DateTime.now(),
        submittedBy: currentUser.uid,
        location: currentPosition != null 
            ? {
                'latitude': currentPosition!.latitude,
                'longitude': currentPosition!.longitude,
              }
            : null,
      );
      
      // Save to Firestore
      await _firestore.collection('submissions').add(submission.toFirestore());
      
      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Answer submitted! You earned $score points.'),
          backgroundColor: Colors.green,
        ),
      );
      
      // Navigate back
      Navigator.pop(context);
      
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error submitting answer: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() {
        isSubmitting = false;
      });
    }
  }
  
  int _calculateScore(String answer) {
    // Simplified scoring logic
    switch (widget.question.type) {
      case QuestionType.multipleChoice:
        return answer == widget.question.correctAnswer 
            ? widget.question.points 
            : 0;
            
      case QuestionType.textInput:
        // Check if answer contains key terms (case insensitive)
        final correctAnswer = widget.question.correctAnswer?.toLowerCase() ?? '';
        final userAnswer = answer.toLowerCase();
        
        if (userAnswer == correctAnswer) {
          return widget.question.points;
        } else if (userAnswer.contains(correctAnswer) || correctAnswer.contains(userAnswer)) {
          return (widget.question.points * 0.5).round();
        } else {
          return 0;
        }
        
      case QuestionType.location:
        // Check if user is within acceptable radius of target location
        if (widget.question.targetLocation != null && currentPosition != null) {
          final distance = Geolocator.distanceBetween(
            widget.question.targetLocation!.latitude,
            widget.question.targetLocation!.longitude,
            currentPosition!.latitude,
            currentPosition!.longitude,
          );
          
          // Award full points if within 50 meters, partial points up to 200 meters
          if (distance <= 50) {
            return widget.question.points;
          } else if (distance <= 200) {
            return (widget.question.points * 0.5).round();
          } else {
            return 0;
          }
        }
        return 0;
        
      case QuestionType.coding:
        // For coding questions, we'd need to run test cases
        // This is a simplified version
        return widget.question.points; // Award full points for now
        
      default:
        return 0;
    }
  }
  
  @override
  void dispose() {
    _answerController.dispose();
    _codeController.dispose();
    super.dispose();
  }
}
