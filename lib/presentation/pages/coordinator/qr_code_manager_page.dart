import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../models/question.dart';
import '../../../services/auth_service.dart';

class QRCodeManagerPage extends StatefulWidget {
  const QRCodeManagerPage({super.key});

  @override
  State<QRCodeManagerPage> createState() => _QRCodeManagerPageState();
}

class _QRCodeManagerPageState extends State<QRCodeManagerPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AuthService _authService = AuthService();
  final TextEditingController _searchController = TextEditingController();
  
  String _searchQuery = '';
  String? currentUserId;

  @override
  void initState() {
    super.initState();
    currentUserId = _authService.currentUserId;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('QR Code Manager'),
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _showGenerateQRDialog,
          ),
          IconButton(
            icon: const Icon(Icons.download),
            onPressed: _downloadAllQRCodes,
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
                hintText: 'Search questions...',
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
          
          // Stats Row
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: StreamBuilder<QuerySnapshot>(
              stream: _getQuestionsStream(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const SizedBox();
                }
                
                final questions = snapshot.data!.docs;
                final withQR = questions.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  return (data['qrCode'] ?? '').toString().isNotEmpty;
                }).length;
                
                return Row(
                  children: [
                    Expanded(
                      child: _buildStatCard('Total Questions', questions.length.toString(), Icons.quiz, Colors.blue),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildStatCard('With QR Codes', withQR.toString(), Icons.qr_code, Colors.green),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildStatCard('Missing QR', (questions.length - withQR).toString(), Icons.warning, Colors.orange),
                    ),
                  ],
                );
              },
            ),
          ),
          
          const SizedBox(height: 16),
          
          // Questions List
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _getQuestionsStream(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.qr_code, size: 64, color: Colors.grey),
                        SizedBox(height: 16),
                        Text(
                          'No questions found',
                          style: TextStyle(fontSize: 18, color: Colors.grey),
                        ),
                        Text(
                          'Create questions to generate QR codes',
                          style: TextStyle(fontSize: 14, color: Colors.grey),
                        ),
                      ],
                    ),
                  );
                }
                
                // Filter questions based on search
                final questions = snapshot.data!.docs.where((doc) {
                  final questionData = doc.data() as Map<String, dynamic>;
                  final title = (questionData['title'] ?? '').toString().toLowerCase();
                  final content = (questionData['content'] ?? '').toString().toLowerCase();
                  return _searchQuery.isEmpty || 
                      title.contains(_searchQuery) || 
                      content.contains(_searchQuery);
                }).toList();
                
                if (questions.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.search_off, size: 64, color: Colors.grey),
                        SizedBox(height: 16),
                        Text(
                          'No questions match your search',
                          style: TextStyle(fontSize: 18, color: Colors.grey),
                        ),
                      ],
                    ),
                  );
                }
                
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: questions.length,
                  itemBuilder: (context, index) {
                    final doc = questions[index];
                    final questionData = doc.data() as Map<String, dynamic>;
                    final question = Question.fromFirestore(doc, null);
                    
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      elevation: 2,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    question.title,
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                if (question.qrCode.isNotEmpty)
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Colors.green.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.qr_code, size: 16, color: Colors.green),
                                        SizedBox(width: 4),
                                        Text('QR Ready', style: TextStyle(color: Colors.green, fontSize: 12)),
                                      ],
                                    ),
                                  )
                                else
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Colors.orange.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.warning, size: 16, color: Colors.orange),
                                        SizedBox(width: 4),
                                        Text('No QR', style: TextStyle(color: Colors.orange, fontSize: 12)),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              question.content,
                              style: const TextStyle(fontSize: 16),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                _buildTypeChip(question.type.toString().split('.').last),
                                const SizedBox(width: 8),
                                Text('${question.points} pts'),
                                const Spacer(),
                                if (question.qrCode.isNotEmpty) ...[
                                  TextButton.icon(
                                    onPressed: () => _showQRCodeDialog(question),
                                    icon: const Icon(Icons.visibility, size: 16),
                                    label: const Text('View'),
                                  ),
                                  TextButton.icon(
                                    onPressed: () => _downloadQRCode(question),
                                    icon: const Icon(Icons.download, size: 16),
                                    label: const Text('Download'),
                                  ),
                                ] else ...[
                                  ElevatedButton.icon(
                                    onPressed: () => _generateQRCode(question),
                                    icon: const Icon(Icons.qr_code, size: 16),
                                    label: const Text('Generate QR'),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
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
  
  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Card(
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Icon(icon, size: 24, color: color),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: const TextStyle(
                fontSize: 10,
                color: Colors.grey,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildTypeChip(String type) {
    final colors = {
      'mcq': Colors.blue,
      'text': Colors.green,
      'location': Colors.orange,
      'coding': Colors.purple,
    };
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: (colors[type] ?? Colors.grey).withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        type.toUpperCase(),
        style: TextStyle(
          color: colors[type] ?? Colors.grey,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
  
  void _showQRCodeDialog(Question question) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(question.title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: QrImageView(
                data: question.qrCode,
                version: QrVersions.auto,
                size: 200.0,
                backgroundColor: Colors.white,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'QR Code Data:',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                question.qrCode,
                style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _downloadQRCode(question);
            },
            child: const Text('Download'),
          ),
        ],
      ),
    );
  }
  
  void _showGenerateQRDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Generate QR Codes'),
        content: const Text('This will generate QR codes for all questions that don\'t have one. Continue?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await _generateAllQRCodes();
            },
            child: const Text('Generate All'),
          ),
        ],
      ),
    );
  }
  
  Future<void> _generateQRCode(Question question) async {
    try {
      // Generate QR code data (URL to access this question)
      final qrData = 'https://scanvision.app/question/${question.id}';
      
      await _firestore.collection('questions').doc(question.id).update({
        'qrCode': qrData,
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('QR code generated for "${question.title}"')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error generating QR code: $e')),
      );
    }
  }
  
  Future<void> _generateAllQRCodes() async {
    try {
      final questionsSnapshot = await _firestore
          .collection('questions')
          .where('qrCode', isEqualTo: '')
          .get();
      
      int generated = 0;
      for (var doc in questionsSnapshot.docs) {
        final qrData = 'https://scanvision.app/question/${doc.id}';
        await doc.reference.update({'qrCode': qrData});
        generated++;
      }
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Generated $generated QR codes successfully')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error generating QR codes: $e')),
      );
    }
  }
  
  void _downloadQRCode(Question question) {
    // In a real app, this would save the QR code image to the device
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('QR code for "${question.title}" downloaded')),
    );
  }
  
  void _downloadAllQRCodes() {
    // In a real app, this would download all QR codes as a ZIP file
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('All QR codes download started')),
    );
  }
  
  Stream<QuerySnapshot> _getQuestionsStream() {
    return _firestore
        .collection('questions')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }
  
  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}
