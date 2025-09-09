import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_widget_from_html/flutter_widget_from_html.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'library_state.dart'; // Assuming this exists for Provider
import 'api_service.dart'; // Import the new service
import 'ai_chat_bottom_sheet.dart'; // Import the AI chat widget

class TopicDetailsPage extends StatefulWidget {
  final int courseId;
  final String topicNameId;
  final String topicName;

  const TopicDetailsPage({
    super.key,
    required this.courseId,
    required this.topicNameId,
    required this.topicName,
  });

  @override
  State<TopicDetailsPage> createState() => _TopicDetailsPageState();
}

class _TopicDetailsPageState extends State<TopicDetailsPage>
    with SingleTickerProviderStateMixin {
  late Future<Map<String, dynamic>> _topicDetailsFuture;
  final ApiService _apiService = ApiService();

  late final AnimationController _animationController;
  late final Animation<double> _fadeAnimation;
  bool _isFullScreen = false;

  // State for preserving AI chat history is now the single source of truth
  final List<ChatMessage> _chatHistory = [];
  bool _isAiThinking = false;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeIn,
    );
    _fetchTopicDetails();

    // Add the initial AI message only if the history is empty
    if (_chatHistory.isEmpty) {
      _chatHistory.add(ChatMessage(
        text: "Hello! How can I help you understand this topic better?",
        isUser: false,
      ));
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    if (_isFullScreen) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
    super.dispose();
  }

  void _fetchTopicDetails() {
    setState(() {
      _topicDetailsFuture = _apiService.fetchTopicDetails(
        courseId: widget.courseId,
        topicNameId: widget.topicNameId,
      );
    });
  }

  // This function manages the state of the chat history
  Future<void> _handleAiQuery(String query, String context) async {
    if (query.isEmpty || _isAiThinking) return;

    // Update the state for the entire page
    setState(() {
      _chatHistory.add(ChatMessage(text: query, isUser: true));
      _isAiThinking = true;
    });

    try {
      final response = await _apiService.getAiInsight(prompt: query, context: context);
      if (mounted) {
        setState(() {
          _chatHistory.add(ChatMessage(text: response, isUser: false));
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _chatHistory.add(ChatMessage(
            text: "Sorry, I couldn't process that. Please try again.",
            isUser: false,
          ));
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isAiThinking = false;
        });
      }
    }
  }

  // This method now correctly passes state to the bottom sheet
  void _showAiChat(String topicContent) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        // StatefulBuilder ensures the bottom sheet UI updates when the chat history changes
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return SizedBox(
              height: MediaQuery.of(context).size.height * 0.8,
              child: AiChatBottomSheet(
                // Pass the state down to the child widget
                messages: _chatHistory,
                isThinking: _isAiThinking,
                onSendMessage: (query) async {
                  // This now calls the handler that lives in this state
                  await _handleAiQuery(query, topicContent);
                  // Trigger a rebuild of just the bottom sheet's content
                  if (mounted) {
                    setModalState(() {});
                  }
                },
              ),
            );
          },
        );
      },
    );
  }

  void _toggleFullScreen() {
    setState(() => _isFullScreen = !_isFullScreen);
    if (_isFullScreen) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    } else {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
  }

  String _styledHtml(String rawHtml, BuildContext context) {
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;

    final textColor = isDarkMode ? '#FFFFFF' : '#1F2937';
    final tableHeaderBg = isDarkMode ? '#374151' : '#F3F4F6';
    final codeBg = isDarkMode ? '#1F2937' : '#F3F4F6';
    final borderColor = isDarkMode ? '#4B5563' : '#E5E7EB';

    final customCss = '''
      <style>
        * { 
          line-height: 1.6; 
          color: $textColor;
        }
        table { 
          border-collapse: collapse; 
          width: 100%; 
          margin: 1em 0; 
        }
        th, td { 
          border: 1px solid $borderColor; 
          padding: 10px; 
          vertical-align: top; 
        }
        th { 
          background: $tableHeaderBg; 
          font-weight: 600; 
          text-align: left; 
        }
        img { 
          max-width: 100%; 
          height: auto; 
          border-radius: 8px; 
        }
        ul, ol { 
          padding-left: 1.5em; 
        }
        p { 
          margin: 0.5em 0; 
        }
        h1, h2, h3 { 
          margin: 0.8em 0 0.4em; 
        }
        code, pre { 
          background: $codeBg; 
          padding: 8px 12px; 
          border-radius: 6px; 
          white-space: pre-wrap; 
          word-break: break-all; 
          font-family: 'Courier New', Courier, monospace; 
        }
      </style>
    ''';
    return '$customCss$rawHtml';
  }

  Future<void> _saveToCache(String html, String topicName) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = 'cached_topic_${widget.topicNameId}';
      final data = {
        'topicName': topicName,
        'topicNameId': widget.topicNameId,
        'courseId': widget.courseId,
        'htmlContent': _styledHtml(html, context),
        'savedAt': DateTime.now().toIso8601String(),
      };
      await prefs.setString(key, jsonEncode(data));

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('"$topicName" saved for offline access')),
      );
      Provider.of<LibraryState>(context, listen: false).triggerRefresh();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to save content: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.topicName.isNotEmpty ? widget.topicName : 'Topic Details';

    return Scaffold(
      body: FutureBuilder<Map<String, dynamic>>(
        future: _topicDetailsFuture,
        builder: (context, snapshot) {
          final String topicContent = snapshot.data != null
              ? (snapshot.data!['current_topic']['text_data']?.toString() ??
              'No content available.')
              : '';

          return Stack(
            children: [
              Column(
                children: [
                  if (!_isFullScreen) _Header(title: title),
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: () async => _fetchTopicDetails(),
                      child: _buildBody(snapshot),
                    ),
                  ),
                ],
              ),
              if (snapshot.connectionState == ConnectionState.done &&
                  !snapshot.hasError &&
                  snapshot.data != null &&
                  !_isFullScreen)
                Positioned(
                  bottom: 24,
                  right: 24,
                  child: FloatingActionButton(
                    backgroundColor: const Color(0xFF6366F1),
                    elevation: 6,
                    shape: const CircleBorder(),
                    onPressed: () => _showAiChat(topicContent),
                    tooltip: 'Ask AI',
                    child: const Icon(Icons.auto_awesome, color: Colors.white, size: 22),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildBody(AsyncSnapshot<Map<String, dynamic>> snapshot) {
    if (snapshot.connectionState == ConnectionState.waiting) {
      return const _LoadingState();
    }
    if (snapshot.hasError) {
      return _ErrorState(
        message: snapshot.error.toString(),
        onRetry: _fetchTopicDetails,
      );
    }
    if (!snapshot.hasData || snapshot.data == null) {
      return const _EmptyState();
    }

    _animationController.forward();
    return _Content(
      topicData: snapshot.data!,
      fadeAnimation: _fadeAnimation,
      isFullScreen: _isFullScreen,
      onToggleFullScreen: _toggleFullScreen,
      onSave: (html, name) => _saveToCache(html, name),
      styledHtml: (html) => _styledHtml(html, context),
      courseId: widget.courseId,
    );
  }
}

// --- UI WIDGETS ---

class _Content extends StatelessWidget {
  final Map<String, dynamic> topicData;
  final Animation<double> fadeAnimation;
  final bool isFullScreen;
  final VoidCallback onToggleFullScreen;
  final Function(String, String) onSave;
  final Function(String) styledHtml;
  final int courseId;

  const _Content({
    required this.topicData,
    required this.fadeAnimation,
    required this.isFullScreen,
    required this.onToggleFullScreen,
    required this.onSave,
    required this.styledHtml,
    required this.courseId,
  });

  @override
  Widget build(BuildContext context) {
    final currentTopic = topicData['current_topic'];
    final topicContent =
        currentTopic['text_data']?.toString().trim() ?? '';
    final topicName = currentTopic['topic']?.toString() ?? 'Untitled';
    final previousTopics = (topicData['previous_topics'] as List? ?? []);
    final nextTopics = (topicData['next_topics'] as List? ?? []);

    if (topicContent.isEmpty) {
      return const _EmptyState();
    }

    return FadeTransition(
      opacity: fadeAnimation,
      child: GestureDetector(
        onDoubleTap: onToggleFullScreen,
        child: Stack(
          children: [
            SingleChildScrollView(
              padding: isFullScreen ? EdgeInsets.zero : const EdgeInsets.fromLTRB(16, 16, 16, 80),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!isFullScreen)
                    Row(
                      children: [
                        Expanded(
                          child: _ActionButton(
                            icon: Icons.download_for_offline_outlined,
                            label: 'Save Offline',
                            onTap: () => onSave(topicContent, topicName),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _ActionButton(
                            icon: Icons.check_circle_outline,
                            label: 'Mark Done',
                            onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Marked as Completed')),
                            ),
                            isPrimary: false,
                          ),
                        ),
                      ],
                    ),
                  if (!isFullScreen) const SizedBox(height: 20),

                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeInOut,
                    padding: isFullScreen
                        ? const EdgeInsets.symmetric(vertical: 40, horizontal: 16)
                        : const EdgeInsets.all(16.0),
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardColor,
                      borderRadius: BorderRadius.circular(isFullScreen ? 0 : 12),
                      border: isFullScreen ? null : Border.all(color: Theme.of(context).dividerColor),
                    ),
                    child: Stack(
                      children: [
                        HtmlWidget(
                          styledHtml(topicContent),
                          textStyle: GoogleFonts.poppins(fontSize: 15, height: 1.7),
                        ),
                        Positioned(
                          top: 4,
                          right: 4,
                          child: IconButton(
                            icon: Icon(
                              isFullScreen ? Icons.fullscreen_exit : Icons.fullscreen,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                            onPressed: onToggleFullScreen,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!isFullScreen) const SizedBox(height: 24),

                  if (!isFullScreen)
                    Row(
                      children: [
                        if (previousTopics.isNotEmpty)
                          Expanded(
                            child: _NavButton(
                              label: 'Previous',
                              icon: Icons.arrow_back,
                              onTap: () => _navigateTo(context, previousTopics.first),
                            ),
                          ),
                        if (previousTopics.isNotEmpty && nextTopics.isNotEmpty)
                          const SizedBox(width: 12),
                        if (nextTopics.isNotEmpty)
                          Expanded(
                            child: _NavButton(
                              label: 'Next',
                              icon: Icons.arrow_forward,
                              primary: true,
                              onTap: () => _navigateTo(context, nextTopics.first),
                            ),
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _navigateTo(BuildContext context, Map<String, dynamic> topic) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => TopicDetailsPage(
          courseId: courseId,
          topicNameId: topic['topic_name_id'].toString(),
          topicName: topic['topic']?.toString() ?? '...',
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.title});
  final String title;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top + 5, bottom: 15, left: 5, right: 15),
      decoration: const BoxDecoration(
        color: Color(0xFF4F46E5),
        boxShadow: [
          BoxShadow(color: Colors.black12, blurRadius: 5, offset: Offset(0, 2)),
        ],
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
          Expanded(
            child: Text(
              title,
              style: GoogleFonts.poppins(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({required this.icon, required this.label, required this.onTap, this.isPrimary = true});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isPrimary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;

    Color? backgroundColor;
    Color? foregroundColor;

    if (isPrimary) {
      backgroundColor = theme.colorScheme.primary.withOpacity(0.1);
      foregroundColor = theme.colorScheme.primary;
    } else {
      if (isDarkMode) {
        backgroundColor = theme.dividerColor;
        foregroundColor = theme.textTheme.bodyLarge?.color;
      } else {
        backgroundColor = const Color(0xFFD1FAE5); // Light green background
        foregroundColor = const Color(0xFF065F46); // Dark green text
      }
    }

    return ElevatedButton.icon(
      icon: Icon(icon, size: 18),
      label: Text(label),
      onPressed: onTap,
      style: ElevatedButton.styleFrom(
        foregroundColor: foregroundColor,
        backgroundColor: backgroundColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        elevation: 0,
        padding: const EdgeInsets.symmetric(vertical: 10),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({required this.label, required this.icon, required this.onTap, this.primary = false});
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ElevatedButton(
      onPressed: onTap,
      style: ElevatedButton.styleFrom(
        foregroundColor: primary ? Colors.white : theme.colorScheme.primary,
        backgroundColor: primary ? theme.colorScheme.primary : theme.cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: theme.colorScheme.primary),
        ),
        padding: const EdgeInsets.symmetric(vertical: 14),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (!primary) Icon(icon, size: 18),
          SizedBox(width: primary ? 0 : 8),
          Text(label, style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
          SizedBox(width: primary ? 8 : 0),
          if (primary) Icon(icon, size: 18),
        ],
      ),
    );
  }
}

class _LoadingState extends StatelessWidget {
  const _LoadingState();
  @override
  Widget build(BuildContext context) => const Center(child: CircularProgressIndicator());
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();
  @override
  Widget build(BuildContext context) => Center(child: Text('No content available.', style: GoogleFonts.poppins()));
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(message, textAlign: TextAlign.center, style: GoogleFonts.poppins(color: Theme.of(context).colorScheme.error)),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
              onPressed: onRetry,
              style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.error,
                  foregroundColor: Theme.of(context).colorScheme.onError
              ),
            )
          ],
        ),
      ),
    );
  }
}
