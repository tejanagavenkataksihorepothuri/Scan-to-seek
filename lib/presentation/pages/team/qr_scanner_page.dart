import 'dart:io';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../services/auth_service.dart';
import '../../../models/question.dart';

class QRScannerPage extends StatefulWidget {
  const QRScannerPage({super.key});

  @override
  State<QRScannerPage> createState() => _QRScannerPageState();
}

class _QRScannerPageState extends State<QRScannerPage> {
  MobileScannerController cameraController = MobileScannerController();
  String? result;
  bool isScanning = true;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AuthService _authService = AuthService();

  @override
  void dispose() {
    cameraController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('QR Code Scanner'),
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: Icon(isScanning ? Icons.pause : Icons.play_arrow),
            onPressed: () {
              setState(() {
                if (isScanning) {
                  cameraController.stop();
                } else {
                  cameraController.start();
                }
                isScanning = !isScanning;
              });
            },
          ),
          IconButton(
            icon: const Icon(Icons.flash_on),
            onPressed: () async {
              await cameraController.toggleTorch();
            },
          ),
        ],
      ),
      body: Column(
        children: <Widget>[
          Expanded(
            flex: 4,
            child: _buildQrView(context),
          ),
          Expanded(
            flex: 1,
            child: Container(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (result != null)
                    Text(
                      'Scanned: $result',
                      style: const TextStyle(fontSize: 16),
                      textAlign: TextAlign.center,
                    )
                  else
                    const Column(
                      children: [
                        Icon(
                          Icons.qr_code_scanner,
                          size: 48,
                          color: Colors.grey,
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Scan a QR code to continue',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      ElevatedButton.icon(
                        onPressed: () {
                          cameraController.start();
                          setState(() {
                            result = null;
                            isScanning = true;
                          });
                        },
                        icon: const Icon(Icons.refresh),
                        label: const Text('Scan Again'),
                      ),
                      ElevatedButton.icon(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close),
                        label: const Text('Cancel'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildQrView(BuildContext context) {
    var scanArea = (MediaQuery.of(context).size.width < 400 ||
            MediaQuery.of(context).size.height < 400)
        ? 250.0
        : 300.0;

    return MobileScanner(
      controller: cameraController,
      onDetect: _onDetect,
    );
  }

  void _onDetect(BarcodeCapture capture) {
    final List<Barcode> barcodes = capture.barcodes;
    for (final barcode in barcodes) {
      if (barcode.rawValue != null && isScanning) {
        setState(() {
          result = barcode.rawValue;
          isScanning = false;
        });
        _handleQRCode(barcode.rawValue!);
        break;
      }
    }
  }

  Future<void> _handleQRCode(String qrCode) async {
    try {
      // Parse QR code - expect format: "scan_to_seek://question/{questionId}"
      if (qrCode.startsWith('scan_to_seek://question/')) {
        final questionId = qrCode.split('/').last;
        await _processQuestion(questionId);
      } else if (qrCode.startsWith('scan_to_seek://hunt/')) {
        final huntId = qrCode.split('/').last;
        await _processHunt(huntId);
      } else {
        _showErrorDialog('Invalid QR Code', 'This QR code is not valid for Scan to Seek.');
      }
    } catch (e) {
      _showErrorDialog('Error', 'Failed to process QR code: ${e.toString()}');
    }
  }

  Future<void> _processQuestion(String questionId) async {
    try {
      // Get the question from Firestore
      final questionDoc = await _firestore.collection('questions').doc(questionId).get();
      
      if (!questionDoc.exists) {
        _showErrorDialog('Question Not Found', 'This question no longer exists.');
        return;
      }

      final question = Question.fromFirestore(questionDoc, null);
      
      // Check if user's team has already answered this question
      final currentUser = await _authService.getUserData(_authService.currentUserId!);
      if (currentUser?.teamId == null) {
        _showErrorDialog('No Team', 'You must be part of a team to answer questions.');
        return;
      }

      final existingSubmission = await _firestore
          .collection('submissions')
          .where('teamId', isEqualTo: currentUser!.teamId)
          .where('questionId', isEqualTo: questionId)
          .get();

      if (existingSubmission.docs.isNotEmpty) {
        _showErrorDialog('Already Answered', 'Your team has already answered this question.');
        return;
      }

      // Navigate to question page
      Navigator.pop(context); // Close scanner
      Navigator.pushNamed(
        context,
        '/team/question',
        arguments: {
          'questionId': questionId,
          'question': question,
        },
      );

    } catch (e) {
      _showErrorDialog('Error', 'Failed to load question: ${e.toString()}');
    }
  }

  Future<void> _processHunt(String huntId) async {
    try {
      // Get the hunt from Firestore
      final huntDoc = await _firestore.collection('treasure_hunts').doc(huntId).get();
      
      if (!huntDoc.exists) {
        _showErrorDialog('Hunt Not Found', 'This treasure hunt no longer exists.');
        return;
      }

      // Navigate to hunt details
      Navigator.pop(context); // Close scanner
      Navigator.pushNamed(
        context,
        '/team/hunt-details',
        arguments: huntId,
      );

    } catch (e) {
      _showErrorDialog('Error', 'Failed to load hunt: ${e.toString()}');
    }
  }

  void _showErrorDialog(String title, String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              cameraController.start();
              setState(() {
                result = null;
                isScanning = true;
              });
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}
