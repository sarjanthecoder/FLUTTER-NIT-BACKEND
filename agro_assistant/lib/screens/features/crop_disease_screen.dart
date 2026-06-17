import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:http/http.dart' as http;
import '../../services/api_service.dart';

class CropDiseaseScreen extends StatefulWidget {
  const CropDiseaseScreen({super.key});

  @override
  State<CropDiseaseScreen> createState() => _CropDiseaseScreenState();
}

class _CropDiseaseScreenState extends State<CropDiseaseScreen> {
  final ImagePicker _picker = ImagePicker();
  File? _imageFile;
  bool _isLoading = false;
  String? _predictionReport;
  bool _isBrief = false;
  
  // Translation
  String _selectedLanguage = "English";
  bool _isTranslating = false;

  // Follow-up Chat
  final TextEditingController _chatController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<Map<String, String>> _chatHistory = [];
  bool _chatLoading = false;

  // Pick an image
  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(source: source, imageQuality: 85);
      if (picked != null) {
        setState(() {
          _imageFile = File(picked.path);
          _predictionReport = null;
          _chatHistory.clear();
        });
      }
    } catch (e) {
      _showError('Failed to capture/select image.');
    }
  }

  // Send request to Flask /predict endpoint
  Future<void> _analyzeLeaf() async {
    if (_imageFile == null) {
      _showError('Please upload/capture a leaf image first.');
      return;
    }

    setState(() {
      _isLoading = true;
      _predictionReport = null;
      _chatHistory.clear();
    });

    try {
      final uri = Uri.parse('${ApiService.baseUrl}/predict');
      final request = http.MultipartRequest('POST', uri);
      
      // Attach file
      request.files.add(await http.MultipartFile.fromPath('leaf', _imageFile!.path));
      
      // Attach form parameters
      request.fields['source'] = 'upload';
      request.fields['brief'] = _isBrief ? 'true' : 'false';

      // Attach Authorization token if available
      final response = await request.send();
      if (response.statusCode == 200) {
        final resBody = await response.stream.bytesToString();
        final decoded = jsonDecode(resBody);
        setState(() {
          _predictionReport = decoded['prediction_text'] ?? decoded['text'] ?? 'Diagnosis complete.';
          _selectedLanguage = "English";
        });
      } else {
        _showError('Backend returned an error. Status code: ${response.statusCode}');
      }
    } catch (e) {
      _showError('Prediction failed. Make sure Flask backend is running.');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // Call /translate-report
  Future<void> _translateReport(String language) async {
    if (_predictionReport == null || language == "English") return;
    setState(() {
      _isTranslating = true;
    });

    try {
      final response = await ApiService.post('/translate-report', {
        'text': _predictionReport,
        'language': language,
      });
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        setState(() {
          _predictionReport = decoded['translated_text'];
          _selectedLanguage = language;
        });
      } else {
        _showError('Translation failed.');
      }
    } catch (e) {
      _showError('Failed to connect to translation service.');
    } finally {
      setState(() {
        _isTranslating = false;
      });
    }
  }

  // Call /ask-leaf-followup
  Future<void> _sendChatMessage() async {
    final query = _chatController.text.trim();
    if (query.isEmpty || _predictionReport == null) return;

    setState(() {
      _chatHistory.add({'role': 'user', 'text': query});
      _chatController.clear();
      _chatLoading = true;
    });
    
    // Scroll to bottom
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });

    try {
      final response = await ApiService.post('/ask-leaf-followup', {
        'question': query,
        'report': _predictionReport,
      });
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        setState(() {
          _chatHistory.add({'role': 'ai', 'text': decoded['answer']});
        });
      } else {
        setState(() {
          _chatHistory.add({'role': 'ai', 'text': 'Failed to get a response from AI.'});
        });
      }
    } catch (e) {
      setState(() {
        _chatHistory.add({'role': 'ai', 'text': 'Connection error. Make sure server is running.'});
      });
    } finally {
      setState(() {
        _chatLoading = false;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      });
    }
  }

  void _showError(String msg) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: Colors.redAccent),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF050505),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A0A0A),
        elevation: 0,
        leading: (ModalRoute.of(context)?.canPop ?? false)
            ? IconButton(
                icon: const Icon(LucideIcons.arrow_left, color: Colors.white),
                onPressed: () => Navigator.pop(context),
              )
            : IconButton(
                icon: const Icon(LucideIcons.menu, color: Colors.white),
                onPressed: () => Scaffold.of(context).openDrawer(),
              ),
        title: const Text('🔬 Crop Disease Detection', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Instructions
            const Text(
              'Upload a Crop Leaf photo',
              style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            const Text(
              'AI diagnoses diseases, category, priority, and suggests treatments.',
              style: TextStyle(color: Colors.white54, fontSize: 13),
            ),
            const SizedBox(height: 20),

            // Image Preview Panel
            Container(
              height: 250,
              width: double.infinity,
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B).withOpacity(0.4),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.white12),
              ),
              child: _imageFile == null
                  ? Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(LucideIcons.image, size: 50, color: Colors.green.shade400.withOpacity(0.5)),
                        const SizedBox(height: 12),
                        const Text('No Image selected', style: TextStyle(color: Colors.white38, fontSize: 14)),
                      ],
                    )
                  : ClipRRect(
                      borderRadius: BorderRadius.circular(22),
                      child: Image.file(_imageFile!, fit: BoxFit.cover),
                    ),
            ),
            const SizedBox(height: 16),

            // Controls (Camera/Gallery/Analyze)
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickImage(ImageSource.camera),
                    icon: const Icon(LucideIcons.camera, size: 18),
                    label: const Text('Camera'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white24),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickImage(ImageSource.gallery),
                    icon: const Icon(LucideIcons.image, size: 18),
                    label: const Text('Gallery'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white24),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Brief Mode Toggle & Analyze Button
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Text('Brief Mode', style: TextStyle(color: Colors.white70, fontSize: 13)),
                    const SizedBox(width: 4),
                    Switch(
                      value: _isBrief,
                      activeColor: const Color(0xFF16A34A),
                      onChanged: (val) {
                        setState(() {
                          _isBrief = val;
                        });
                      },
                    ),
                  ],
                ),
                ElevatedButton.icon(
                  onPressed: _imageFile == null || _isLoading ? null : _analyzeLeaf,
                  icon: _isLoading
                      ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2))
                      : const Icon(LucideIcons.sparkles, size: 16),
                  label: Text(_isLoading ? 'Analyzing...' : 'Diagnose Leaf'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF16A34A),
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: Colors.white12,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 28),

            // Report Output Panel
            if (_predictionReport != null) ...[
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: const Color(0xFF0F172A),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: Colors.green.shade500.withOpacity(0.2)),
                ),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          '📋 DIAGNOSIS REPORT',
                          style: TextStyle(color: Color(0xFF4ADE80), fontWeight: FontWeight.bold, fontSize: 14, letterSpacing: 0.8),
                        ),
                        
                        // Language Translator Selector
                        _isTranslating
                            ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Color(0xFF4ADE80), strokeWidth: 2))
                            : DropdownButton<String>(
                                value: _selectedLanguage,
                                dropdownColor: const Color(0xFF1E293B),
                                underline: const SizedBox(),
                                icon: const Icon(LucideIcons.languages, color: Color(0xFF4ADE80), size: 16),
                                style: const TextStyle(color: Color(0xFF4ADE80), fontSize: 12, fontWeight: FontWeight.bold),
                                items: ["English", "Tamil", "Hindi"].map((lang) {
                                  return DropdownMenuItem<String>(
                                    value: lang,
                                    child: Text(lang),
                                  );
                                }).toList(),
                                onChanged: (val) {
                                  if (val != null) {
                                    _translateReport(val);
                                  }
                                },
                              ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _predictionReport!,
                      style: const TextStyle(color: Colors.white, fontSize: 13, height: 1.5, fontFamily: 'monospace'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Follow-up Chat Box
              const Text(
                '💬 Ask follow-up questions',
                style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Container(
                height: 220,
                decoration: BoxDecoration(
                  color: const Color(0xFF0F172A),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white12),
                ),
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    Expanded(
                      child: _chatHistory.isEmpty
                          ? const Center(child: Text('Ask about treatment dose, preventative tips, etc.', style: TextStyle(color: Colors.white38, fontSize: 12)))
                          : ListView.builder(
                              controller: _scrollController,
                              itemCount: _chatHistory.length,
                              itemBuilder: (context, index) {
                                final msg = _chatHistory[index];
                                final isUser = msg['role'] == 'user';
                                return Align(
                                  alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                                  child: Container(
                                    margin: const EdgeInsets.only(bottom: 8),
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                    decoration: BoxDecoration(
                                      color: isUser ? const Color(0xFF16A34A) : const Color(0xFF1E293B),
                                      borderRadius: BorderRadius.only(
                                        topLeft: const Radius.circular(14),
                                        topRight: const Radius.circular(14),
                                        bottomLeft: isUser ? const Radius.circular(14) : Radius.zero,
                                        bottomRight: isUser ? Radius.zero : const Radius.circular(14),
                                      ),
                                    ),
                                    child: Text(
                                      msg['text'] ?? '',
                                      style: const TextStyle(color: Colors.white, fontSize: 13),
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                    if (_chatLoading)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 4),
                        child: SizedBox(width: 14, height: 14, child: CircularProgressIndicator(color: Colors.green, strokeWidth: 2)),
                      ),
                    const Divider(color: Colors.white12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _chatController,
                            style: const TextStyle(color: Colors.white, fontSize: 13),
                            decoration: const InputDecoration(
                              hintText: 'Type follow-up question...',
                              hintStyle: TextStyle(color: Colors.white38),
                              border: InputBorder.none,
                            ),
                            onSubmitted: (_) => _sendChatMessage(),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(LucideIcons.send, color: Color(0xFF4ADE80), size: 18),
                          onPressed: _sendChatMessage,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 40),
            ],
          ],
        ),
      ),
    );
  }
}
