import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:flutter_markdown/flutter_markdown.dart';

class AIPage extends StatefulWidget {
  const AIPage({super.key});

  @override
  State<AIPage> createState() => _AIPageState();
}

class _AIPageState extends State<AIPage> {
  final TextEditingController _chatController = TextEditingController();
  final List<Map<String, dynamic>> _chatHistory = [];
  final ImagePicker _picker = ImagePicker();
  final ScrollController _scrollController = ScrollController();

  String? _selectedImagePath;

  @override
  void dispose() {
    _chatController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage() async {
    final String userMessage = _chatController.text.trim();
    final String? imagePath = _selectedImagePath;

    if (userMessage.isEmpty && imagePath == null) return;

    FocusScope.of(context).unfocus();

    setState(() {
      _chatHistory.add({
        'sender': 'user',
        'message': userMessage,
        'image': imagePath,
        'liked': false,
        'disliked': false,
      });
      _chatHistory.add({
        'sender': 'ai',
        'message': '',
        'image': null,
        'liked': false,
        'disliked': false,
        'isThinking': true,
      });
      _chatController.clear();
      _selectedImagePath = null;
    });

    _scrollToBottom();

    try {
      String? imageBase64;
      if (imagePath != null) {
        final bytes = await File(imagePath).readAsBytes();
        imageBase64 = base64Encode(bytes);
      }

      final relevantHistory = _chatHistory
          .where((msg) => (msg['isThinking'] ?? false) == false && msg['message'] != null && msg['message'].toString().isNotEmpty)
          .toList();

      final lastTenMessages = relevantHistory.length > 10
          ? relevantHistory.sublist(relevantHistory.length - 10)
          : relevantHistory;

      List<Map<String, String>> history = lastTenMessages
          .map((msg) => {
        'role': msg['sender'] == 'user' ? 'user' : 'assistant',
        'content': msg['message'].toString(),
      })
          .toList();

      final response = await http.post(
        Uri.parse('https://notesmedia.in/api/v1-ai'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'prompt': userMessage,
          'image_base_64': imageBase64 ?? '',
          'history': history,
        }),
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        final jsonData = jsonDecode(utf8.decode(response.bodyBytes));
        if (jsonData['response'] != null) {
          setState(() {
            _chatHistory[_chatHistory.length - 1] = {
              'sender': 'ai',
              'message': jsonData['response'],
              'image': null,
              'liked': false,
              'disliked': false,
              'isThinking': false,
            };
          });
          _scrollToBottom();
        } else {
          _handleApiError(jsonData['error'] ?? 'Unknown error');
        }
      } else {
        _handleApiError('Failed to connect to API. Status code: ${response.statusCode}');
      }
    } catch (e) {
      if (!mounted) return;
      _handleApiError('An error occurred: $e');
    }
  }

  void _handleApiError(String error) {
    if (!mounted) return;
    setState(() => _chatHistory.removeLast());
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(error)),
    );
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  Future<void> _pickImage(ImageSource source) async {
    final pickedFile = await _picker.pickImage(source: source);
    if (pickedFile != null) {
      setState(() => _selectedImagePath = pickedFile.path);
    }
  }

  void _showImagePickerOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).cardColor, // Theme-aware color
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.photo_camera, color: Color(0xFF4F46E5)),
            title: Text('Camera',
                style: GoogleFonts.poppins(
                    fontSize: 16, fontWeight: FontWeight.w500)),
            onTap: () {
              Navigator.pop(context);
              _pickImage(ImageSource.camera);
            },
          ),
          ListTile(
            leading: const Icon(Icons.photo_library, color: Color(0xFF4F46E5)),
            title: Text('Gallery',
                style: GoogleFonts.poppins(
                    fontSize: 16, fontWeight: FontWeight.w500)),
            onTap: () {
              Navigator.pop(context);
              _pickImage(ImageSource.gallery);
            },
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  void _toggleLike(int index) {
    setState(() {
      if (_chatHistory[index]['sender'] == 'ai' &&
          !(_chatHistory[index]['isThinking'] ?? false)) {
        _chatHistory[index]['liked'] = !_chatHistory[index]['liked'];
        if (_chatHistory[index]['liked']) {
          _chatHistory[index]['disliked'] = false;
        }
      }
    });
  }

  void _toggleDislike(int index) {
    setState(() {
      if (_chatHistory[index]['sender'] == 'ai' &&
          !(_chatHistory[index]['isThinking'] ?? false)) {
        _chatHistory[index]['disliked'] = !_chatHistory[index]['disliked'];
        if (_chatHistory[index]['disliked']) {
          _chatHistory[index]['liked'] = false;
        }
      }
    });
  }

  Widget _renderMessage(String text) {
    // Define text style based on the current theme
    final textColor = Theme.of(context).brightness == Brightness.dark
        ? Colors.white.withOpacity(0.87)
        : Colors.black87;

    return MarkdownBody(
      data: text,
      selectable: true,
      styleSheet: MarkdownStyleSheet(
        p: GoogleFonts.poppins(
          color: textColor,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _buildChatBubble(Map<String, dynamic> chat, int index) {
    final theme = Theme.of(context);
    bool isUser = chat['sender'] == 'user';
    bool isThinking = chat['isThinking'] ?? false;
    String message = chat['message'] ?? '';

    // Define bubble colors based on theme
    final aiBubbleColor = theme.cardColor;
    final userBubbleColor = const Color(0xFF4F46E5);
    final shadowColor = theme.shadowColor.withOpacity(0.3);

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.8,
        ),
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
        decoration: BoxDecoration(
          color: isUser ? userBubbleColor : aiBubbleColor,
          borderRadius: BorderRadius.circular(16).copyWith(
            topLeft:
            isUser ? const Radius.circular(16) : const Radius.circular(4),
            topRight:
            isUser ? const Radius.circular(4) : const Radius.circular(16),
          ),
          boxShadow: [
            BoxShadow(
              color: shadowColor,
              spreadRadius: 1,
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment:
          isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            if (chat['image'] != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.file(File(chat['image']),
                    height: 150, fit: BoxFit.cover),
              ),
              const SizedBox(height: 8),
            ],
            if (isThinking)
              const ThinkingDots()
            else if (message.isNotEmpty)
              isUser
                  ? Text(
                message,
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              )
                  : _renderMessage(message),
            if (!isUser && !isThinking)
              Align(
                alignment: Alignment.centerRight,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      padding: const EdgeInsets.all(4),
                      constraints: const BoxConstraints(),
                      icon: Icon(
                        chat['liked']
                            ? Icons.thumb_up
                            : Icons.thumb_up_alt_outlined,
                        size: 16,
                        color: chat['liked'] ? Colors.blue : theme.iconTheme.color?.withOpacity(0.6),
                      ),
                      onPressed: () => _toggleLike(index),
                    ),
                    IconButton(
                      padding: const EdgeInsets.all(4),
                      constraints: const BoxConstraints(),
                      icon: Icon(
                        chat['disliked']
                            ? Icons.thumb_down
                            : Icons.thumb_down_alt_outlined,
                        size: 16,
                        color:
                        chat['disliked'] ? Colors.red : theme.iconTheme.color?.withOpacity(0.6),
                      ),
                      onPressed: () => _toggleDislike(index),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // This page now assumes it's a child of a MaterialApp
    // and will use the theme provided by its context.
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        // --- FIX: Set icon theme to white ---
        iconTheme: const IconThemeData(color: Colors.white),
        leading: Navigator.canPop(context) ? const BackButton() : null,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF6366F1), Color(0xFF4F46E5)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        title: Text(
          "NotesMedia Ai",
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Expanded(
            child: _chatHistory.isEmpty
                ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.chat_bubble_outline,
                      size: 40, color: Colors.grey[600]),
                  const SizedBox(height: 16),
                  Text(
                    "Start chatting with your Study Buddy",
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: Colors.grey[600],
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            )
                : ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(12),
              itemCount: _chatHistory.length,
              itemBuilder: (context, index) =>
                  _buildChatBubble(_chatHistory[index], index),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: theme.cardColor, // Theme-aware color
              boxShadow: [
                BoxShadow(
                    color: theme.shadowColor.withOpacity(0.1),
                    blurRadius: 4,
                    offset: const Offset(0, -2)),
              ],
            ),
            child: SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_selectedImagePath != null)
                    Padding(
                      padding: const EdgeInsets.only(
                          left: 12, bottom: 8, right: 12),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.file(
                              File(_selectedImagePath!),
                              height: 60,
                              width: 60,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Text(
                              'Image attached',
                              style: TextStyle(fontStyle: FontStyle.italic),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.cancel,
                                color: Colors.red, size: 24),
                            onPressed: () {
                              setState(() => _selectedImagePath = null);
                            },
                          ),
                        ],
                      ),
                    ),
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.add_a_photo_outlined,
                            color: Color(0xFF4F46E5), size: 24),
                        onPressed: _showImagePickerOptions,
                      ),
                      Expanded(
                        child: TextField(
                          controller: _chatController,
                          style: GoogleFonts.poppins(
                              fontSize: 14, fontWeight: FontWeight.w500),
                          decoration: InputDecoration(
                            hintText: "Type a message...",
                            hintStyle: GoogleFonts.poppins(
                              color: Colors.grey[600],
                              fontWeight: FontWeight.w500,
                            ),
                            border: InputBorder.none,
                            contentPadding:
                            const EdgeInsets.symmetric(horizontal: 8),
                          ),
                          onSubmitted: (_) => _sendMessage(),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.send,
                            color: Color(0xFF4F46E5), size: 24),
                        onPressed: _sendMessage,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Thinking animation
class ThinkingDots extends StatefulWidget {
  const ThinkingDots({super.key});

  @override
  State<ThinkingDots> createState() => _ThinkingDotsState();
}

class _ThinkingDotsState extends State<ThinkingDots>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1200))
      ..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(3, (i) {
        return ScaleTransition(
          scale: Tween<double>(begin: 0.5, end: 1.5).animate(
            CurvedAnimation(
              parent: _controller,
              curve: Interval(i * 0.2, 0.6 + i * 0.2, curve: Curves.easeInOut),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Text(
              "•",
              style: TextStyle(fontSize: 20, color: Colors.grey[600]),
            ),
          ),
        );
      }),
    );
  }
}
