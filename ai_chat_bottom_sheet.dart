import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// A simple model for a chat message
// This class can be moved to its own file if used elsewhere.
class ChatMessage {
  final String text;
  final bool isUser;

  ChatMessage({required this.text, required this.isUser});
}

class AiChatBottomSheet extends StatefulWidget {
  // Receive messages and state from the parent
  final List<ChatMessage> messages;
  final bool isThinking;
  // Callback to send a message
  final Function(String) onSendMessage;

  const AiChatBottomSheet({
    super.key,
    required this.messages,
    required this.isThinking,
    required this.onSendMessage,
  });

  @override
  State<AiChatBottomSheet> createState() => _AiChatBottomSheetState();
}

class _AiChatBottomSheetState extends State<AiChatBottomSheet> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  @override
  void didUpdateWidget(covariant AiChatBottomSheet oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Scroll to the bottom when new messages are added
    if (widget.messages.length > oldWidget.messages.length) {
      // Wait for the frame to build before scrolling
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  // Handles sending the message via the callback
  void _handleSend() {
    final query = _controller.text.trim();
    if (query.isNotEmpty && !widget.isThinking) {
      widget.onSendMessage(query);
      _controller.clear();
      // Unfocus the text field after sending
      FocusScope.of(context).unfocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    // Using a safe area to avoid system UI (like the keyboard)
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
          left: 16,
          right: 16,
          top: 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Text(
              'AI Insights',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF4F46E5),
              ),
            ),
            const SizedBox(height: 16),

            // Chat messages
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.only(bottom: 8),
                itemCount: widget.messages.length,
                itemBuilder: (context, index) {
                  final message = widget.messages[index];
                  return _ChatMessageBubble(message: message);
                },
              ),
            ),

            if (widget.isThinking)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8.0),
                child: Center(child: LinearProgressIndicator(color: Color(0xFF6366F1))),
              ),

            // Input field
            _buildChatInput(),
          ],
        ),
      ),
    );
  }

  Widget _buildChatInput() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12.0),
      child: TextField(
        controller: _controller,
        onSubmitted: (_) => _handleSend(),
        textInputAction: TextInputAction.send,
        decoration: InputDecoration(
          hintText: 'Ask a question...',
          filled: true,
          fillColor: Colors.grey[100],
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(30),
            borderSide: BorderSide.none,
          ),
          suffixIcon: IconButton(
            icon: const Icon(Icons.send, color: Color(0xFF4F46E5)),
            onPressed: _handleSend,
          ),
        ),
        style: GoogleFonts.poppins(),
      ),
    );
  }
}

class _ChatMessageBubble extends StatelessWidget {
  const _ChatMessageBubble({required this.message});
  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: message.isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 5),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: BoxConstraints(
          // Prevent bubbles from being excessively wide
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        decoration: BoxDecoration(
          color: message.isUser ? const Color(0xFF4F46E5) : Colors.grey[200],
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          message.text,
          style: GoogleFonts.poppins(
            color: message.isUser ? Colors.white : Colors.black87,
          ),
        ),
      ),
    );
  }
}
