import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_widget_from_html/flutter_widget_from_html.dart';
import 'library_state.dart'; // Import LibraryState

class LibraryPage extends StatefulWidget {
  const LibraryPage({super.key});

  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage> with TickerProviderStateMixin {
  late TabController _tabController;
  List<Map<String, dynamic>> downloadedNotes = [];
  List<Map<String, dynamic>> savedNotes = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadNotes();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Listen to LibraryState changes
    final libraryState = Provider.of<LibraryState>(context);
    if (libraryState.needsRefresh && mounted) {
      _loadNotes();
      libraryState.clearRefresh();
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadNotes() async {
    final prefs = await SharedPreferences.getInstance();
    // Load downloaded notes
    final downloadKeys = prefs.getKeys().where((key) => key.startsWith('cached_topic_')).toList();
    final List<Map<String, dynamic>> tempDownloadedNotes = [];
    for (final key in downloadKeys) {
      final dataString = prefs.getString(key);
      if (dataString != null) {
        try {
          final data = jsonDecode(dataString) as Map<String, dynamic>;
          tempDownloadedNotes.add({
            'title': data['topicName']?.toString() ?? 'Untitled',
            'subject': 'Course ID: ${data['courseId'] ?? 'Unknown'}',
            'date': _formatDate(data['savedAt']?.toString() ?? ''),
            'topicNameId': data['topicNameId']?.toString() ?? '',
            'htmlContent': data['htmlContent']?.toString() ?? '',
            'key': key,
          });
        } catch (e) {
          // Skip invalid entries
          continue;
        }
      }
    }

    // Load saved notes
    final savedKeys = prefs.getKeys().where((key) => key.startsWith('saved_topic_')).toList();
    final List<Map<String, dynamic>> tempSavedNotes = [];
    for (final key in savedKeys) {
      final dataString = prefs.getString(key);
      if (dataString != null) {
        try {
          final data = jsonDecode(dataString) as Map<String, dynamic>;
          tempSavedNotes.add({
            'title': data['topicName']?.toString() ?? 'Untitled',
            'subject': 'Course ID: ${data['courseId'] ?? 'Unknown'}',
            'date': _formatDate(data['savedAt']?.toString() ?? ''),
            'topicNameId': data['topicNameId']?.toString() ?? '',
            'htmlContent': data['htmlContent']?.toString() ?? '',
            'key': key,
          });
        } catch (e) {
          // Skip invalid entries
          continue;
        }
      }
    }

    if (mounted) {
      setState(() {
        downloadedNotes = tempDownloadedNotes;
        savedNotes = tempSavedNotes;
      });
    }
  }

  String _formatDate(String isoDate) {
    try {
      final date = DateTime.parse(isoDate);
      return "${_getMonth(date.month)} ${date.day}, ${date.year}";
    } catch (_) {
      return "Unknown Date";
    }
  }

  String _getMonth(int month) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return months[month - 1];
  }

  Future<void> _deleteNote(String key, bool isDownloaded) async {
    final prefs = await SharedPreferences.getInstance();
    final success = await prefs.remove(key);
    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${isDownloaded ? "Downloaded" : "Saved"} note removed')),
      );
      await _loadNotes();
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to remove note')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
              child: Text(
                "Library",
                style: GoogleFonts.poppins(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(
                color: Colors.grey[200],
                borderRadius: BorderRadius.circular(30),
              ),
              child: TabBar(
                controller: _tabController,
                indicator: BoxDecoration(
                  color: const Color(0xFF4F46E5),
                  borderRadius: BorderRadius.circular(30),
                ),
                indicatorSize: TabBarIndicatorSize.tab,
                labelColor: Colors.white,
                unselectedLabelColor: Colors.black87,
                labelPadding: const EdgeInsets.symmetric(horizontal: 0),
                padding: const EdgeInsets.all(4),
                dividerColor: Colors.transparent,
                tabs: const [
                  Tab(text: "Downloaded"),
                  Tab(text: "Saved"),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  buildNotesList(downloadedNotes, true),
                  buildNotesList(savedNotes, false),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildNotesList(List<Map<String, dynamic>> notes, bool isDownloaded) {
    if (notes.isEmpty) {
      return Center(
        child: Text(
          "No ${isDownloaded ? "downloaded" : "saved"} notes yet",
          style: GoogleFonts.poppins(color: Colors.grey, fontSize: 14),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: notes.length,
      itemBuilder: (context, index) {
        final note = notes[index];
        return Dismissible(
          key: Key(note['key']),
          background: Container(
            color: Colors.red,
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 20),
            child: const Icon(Icons.delete, color: Colors.white),
          ),
          direction: DismissDirection.endToStart,
          onDismissed: (direction) {
            _deleteNote(note['key'], isDownloaded);
          },
          confirmDismiss: (direction) async {
            return await showDialog(
              context: context,
              builder: (context) => AlertDialog(
                title: Text('Delete ${isDownloaded ? "Downloaded" : "Saved"} Note'),
                content: Text('Are you sure you want to delete "${note["title"]}"?'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: Text('Cancel', style: GoogleFonts.poppins()),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: Text('Delete', style: GoogleFonts.poppins(color: Colors.red)),
                  ),
                ],
              ),
            );
          },
          child: Container(
            margin: const EdgeInsets.only(bottom: 15),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(15),
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.1),
                  spreadRadius: 2,
                  blurRadius: 6,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
              leading: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF4F46E5).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  isDownloaded ? Icons.download_done : Icons.bookmark,
                  color: const Color(0xFF4F46E5),
                ),
              ),
              title: Text(
                note["title"] ?? "Untitled",
                style: GoogleFonts.poppins(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(
                "${note["subject"]} • ${note["date"]}",
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: Colors.grey[600],
                ),
              ),
              trailing: Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey[400]),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => NoteViewerPage(
                      title: note['title'],
                      htmlContent: note['htmlContent'],
                    ),
                  ),
                ).then((_) {
                  // Reload notes when returning from NoteViewerPage
                  Provider.of<LibraryState>(context, listen: false).triggerRefresh();
                });
              },
            ),
          ),
        );
      },
    );
  }
}

class NoteViewerPage extends StatelessWidget {
  final String title;
  final String htmlContent;

  const NoteViewerPage({
    super.key,
    required this.title,
    required this.htmlContent,
  });

  Widget _htmlView(String html) {
    return HtmlWidget(
      html,
      renderMode: RenderMode.column,
      textStyle: GoogleFonts.poppins(
        fontSize: 14,
        height: 1.5,
        color: Colors.grey[700],
      ),
      enableCaching: true,
      onErrorBuilder: (context, element, error) => Text(
        'Error rendering content: $error',
        style: GoogleFonts.poppins(fontSize: 12, color: Colors.redAccent),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF6366F1),
        title: Text(
          title,
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: _htmlView(htmlContent),
      ),
    );
  }
}