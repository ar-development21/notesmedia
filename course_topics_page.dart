import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'topic_details_page.dart';

class CourseTopicsPage extends StatefulWidget {
  final int courseId;
  final String courseName;

  const CourseTopicsPage({
    super.key,
    required this.courseId,
    required this.courseName,
  });

  @override
  State<CourseTopicsPage> createState() => _CourseTopicsPageState();
}

class _CourseTopicsPageState extends State<CourseTopicsPage>
    with SingleTickerProviderStateMixin {
  List<dynamic> _topics = [];
  bool _isLoading = false;
  bool _hasError = false;
  late final AnimationController _animationController;
  late final Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeIn,
    );
    _fetchTopics();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _fetchTopics() async {
    setState(() {
      _isLoading = true;
      _hasError = false;
    });

    try {
      final response = await http.get(
        Uri.parse(
          'https://notesmedia.in/api/get_course_topics?course_id=${widget.courseId}',
        ),
      );
      if (response.statusCode == 200) {
        final jsonData = jsonDecode(response.body);
        if (jsonData['status'] == 'success') {
          if (!mounted) return;
          setState(() {
            _topics = jsonData['data'];
            _isLoading = false;
          });
          _animationController.forward();
        } else {
          if (!mounted) return;
          setState(() {
            _hasError = true;
            _isLoading = false;
          });
        }
      } else {
        if (!mounted) return;
        setState(() {
          _hasError = true;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _hasError = true;
        _isLoading = false;
      });
    }
  }

  // Save topic content for offline
  Future<void> _saveToCache(String topicName, String topicNameId) async {
    try {
      final uri = Uri.parse(
          'https://notesmedia.in/api/get_topic_details?course_id=${widget.courseId}&topic_name_id=$topicNameId');
      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final jsonData = jsonDecode(response.body) as Map<String, dynamic>;
        if (jsonData['status'] == 'success' && jsonData['data'] != null) {
          final topicContent = jsonData['data']['current_topic']['text_data']
              ?.toString()
              .trim() ??
              '';
          if (topicContent.isEmpty) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                    content:
                    Text('No content available to save for $topicName')),
              );
            }
            return;
          }

          final prefs = await SharedPreferences.getInstance();
          final key = 'cached_topic_$topicNameId';
          final data = {
            'topicName': topicName,
            'topicNameId': topicNameId,
            'courseId': widget.courseId,
            'htmlContent': _cleanAndStyleHtml(topicContent),
            'savedAt': DateTime.now().toIso8601String(),
          };
          await prefs.setString(key, jsonEncode(data));
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('$topicName saved for offline access')),
            );
          }
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Failed to fetch topic content')),
            );
          }
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to fetch topic content')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save content: $e')),
        );
      }
    }
  }

  String _cleanAndStyleHtml(String rawHtml) {
    final html = rawHtml
        .replaceAll(RegExp(r'<br\s*/?>\s*<br\s*/?>', multiLine: true), '<br>')
        .replaceAll(RegExp(r'<div>\s*</div>', multiLine: true), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    const tableCss = '''
      <style>
        table{border-collapse:collapse;width:100%;margin:12px 0;}
        th,td{border:1px solid #E5E7EB;padding:8px;vertical-align:top;}
        th{background:#F3F4F6;font-weight:600;}
        tr:nth-child(even){background:#FAFAFA;}
        img{max-width:100%;height:auto;}
        ul{padding-left:1.25rem;}
        ol{padding-left:1.25rem;}
        p{margin:0.4rem 0;}
        h1,h2,h3{margin:0.6rem 0 0.4rem;}
        code,pre{background:#F3F4F6;padding:2px 4px;border-radius:4px;}
      </style>
    ''';

    return '$tableCss$html';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      // Use theme background so it adapts to dark mode
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Column(
        children: [
          // Gradient Header
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF6366F1), Color(0xFF4F46E5)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 6,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            // reduced top padding
            padding: const EdgeInsets.fromLTRB(15, 12, 15, 16),
            child: SafeArea(
              bottom: false,
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back,
                        color: Colors.white, size: 22),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.courseName.isNotEmpty
                          ? widget.courseName
                          : 'Untitled Course',
                      style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Body with Topics
          Expanded(
            child: RefreshIndicator(
              onRefresh: _fetchTopics,
              child: _isLoading
                  ? const Center(
                  child: CircularProgressIndicator(
                      color: Color(0xFF4F46E5)))
                  : _hasError
                  ? _buildErrorState()
                  : _topics.isEmpty
                  ? _buildEmptyState()
                  : _buildTopicList(),
            ),
          ),
        ],
      ),
    );
  }


  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, color: Colors.red, size: 48),
          const SizedBox(height: 10),
          Text(
            'Unable to load topics.\nPlease check your connection.',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: 14,
              color: Colors.red[700],
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: _fetchTopics,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF4F46E5),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
              padding:
              const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
            ),
            child: Text(
              'Retry',
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.topic_outlined,
              size: 50, color: Colors.grey),
          const SizedBox(height: 10),
          Text(
            'No topics available for this course.',
            style: GoogleFonts.poppins(
              fontSize: 14,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopicList() {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return FadeTransition(
      opacity: _fadeAnimation,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        itemCount: _topics.length,
        itemBuilder: (context, index) {
          final topic = _topics[index];
          final topicName = topic['topic']?.toString() ?? 'Untitled Topic';
          final topicDescription =
          (topic['description_seo']?.toString().trim().isNotEmpty ?? false)
              ? topic['description_seo']
              : 'Explore this topic to enhance your knowledge!';

          return GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => TopicDetailsPage(
                    courseId: widget.courseId,
                    topicNameId: topic['topic_name_id'].toString(),
                    topicName: topicName,
                  ),
                ),
              );
            },
            child: Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.cardColor,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: theme.dividerColor.withOpacity(0.3),
                ),
                boxShadow: isDark
                    ? [] // No shadow in dark mode for clean look
                    : [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    spreadRadius: 1,
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Row 1: Icon + Title
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(2.5),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            colors: [
                              const Color(0xFF6366F1).withOpacity(0.7),
                              const Color(0xFF4F46E5).withOpacity(0.7),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                        child: CircleAvatar(
                          radius: 22,
                          backgroundColor: theme.scaffoldBackgroundColor,
                          child: Icon(
                            Icons.menu_book_rounded,
                            size: 26,
                            color: const Color(0xFF4F46E5),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          topicName,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // Row 2: Description + Download Icon
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          topicDescription,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.textTheme.bodyMedium?.color?.withOpacity(0.8),
                            height: 1.4,
                          ),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: Icon(
                          Icons.download_rounded,
                          size: 24,
                          color: isDark ? Colors.teal[300] : const Color(0xFF1E40AF),
                        ),
                        onPressed: () => _saveToCache(
                            topicName, topic['topic_name_id'].toString()),
                        tooltip: 'Save Offline',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

}
