import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'topic_details_page.dart'; // Import TopicDetailsPage

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final TextEditingController _searchController = TextEditingController();
  List<String> _searchHistory = [];
  List<Map<String, dynamic>> _results = [];
  bool _isLoading = false;

  final List<String> _suggestions = [
    "Machine Learning Basics",
    "Data Structures and Algorithms",
    "JEE Main Physics",
    "SSC General Knowledge",
    "B.Tech Calculus",
    "B.C.A Programming",
  ];

  @override
  void initState() {
    super.initState();
    _loadSearchHistory();
    _searchController.addListener(_onSearchChanged);
  }

  Future<void> _loadSearchHistory() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _searchHistory = prefs.getStringList('searchHistory') ?? [];
    });
  }

  Future<void> _saveSearchQuery(String query) async {
    if (query.trim().isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      if (!_searchHistory.contains(query)) {
        _searchHistory.insert(0, query);
        if (_searchHistory.length > 10) _searchHistory.removeLast();
        prefs.setStringList('searchHistory', _searchHistory);
      }
    });
  }

  Future<void> _fetchSearchResults(String query) async {
    if (query.trim().isEmpty) return;

    setState(() {
      _isLoading = true;
      _results = [];
    });

    try {
      final response = await http.get(
        Uri.parse("https://notesmedia.in/api/search?q=$query"),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        setState(() {
          _results = List<Map<String, dynamic>>.from(data['results']);
        });
      } else {
        setState(() {
          _results = [];
        });
      }
    } catch (e) {
      setState(() {
        _results = [];
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _onSearchChanged() {
    final query = _searchController.text.trim();
    if (query.isNotEmpty) {
      _fetchSearchResults(query);
    } else {
      setState(() {
        _results = [];
      });
    }
  }

  void _clearSearchHistory() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _searchHistory.clear();
      prefs.setStringList('searchHistory', _searchHistory);
    });
  }

  void _removeSearchHistoryItem(int index) async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _searchHistory.removeAt(index);
      prefs.setStringList('searchHistory', _searchHistory);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: const Color(0xFF4F46E5),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Search",
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: TextField(
                controller: _searchController,
                autofocus: true,
                style: GoogleFonts.poppins(fontSize: 16),
                decoration: InputDecoration(
                  hintText: "Search notes, subjects...",
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  filled: true,
                  fillColor: Theme.of(context).scaffoldBackgroundColor,
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      _searchController.clear();
                      setState(() {
                        _results = [];
                      });
                    },
                  )
                      : null,
                ),
                onSubmitted: (q) {
                  _saveSearchQuery(q);
                  _fetchSearchResults(q);
                },
              ),
            ),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _searchController.text.isEmpty
                  ? _buildHistoryAndSuggestions()
                  : _buildResults(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResults() {
    if (_results.isEmpty) {
      return Center(
        child: Text(
          "No results found",
          style: GoogleFonts.poppins(fontSize: 16, color: Colors.grey[600]),
        ),
      );
    }

    return ListView.builder(
      itemCount: _results.length,
      itemBuilder: (context, index) {
        final item = _results[index];
        return ListTile(
          title: Text(
            item['topic'] ?? "Untitled Topic",
            style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
          ),
          subtitle: Text(
            item['excerpt'] ?? "",
            style: GoogleFonts.poppins(fontSize: 13, color: Colors.grey[700]),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          onTap: () {
            // Navigate to TopicDetailsPage using slug or topic_name_id
            final topicNameId = item['slug']?.toString() ?? item['topic_name_id']?.toString() ?? '';
            final topicName = item['topic']?.toString() ?? 'Untitled Topic';
            final courseId = item['course_id']?.toString() ?? '1'; // Default to 1 if course_id is missing

            if (topicNameId.isNotEmpty) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => TopicDetailsPage(
                    courseId: int.parse(courseId),
                    topicNameId: topicNameId,
                    topicName: topicName,
                  ),
                ),
              );
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Unable to load topic details')),
              );
            }
          },
        );
      },
    );
  }

  Widget _buildHistoryAndSuggestions() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_searchHistory.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "Recent Searches",
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  GestureDetector(
                    onTap: _clearSearchHistory,
                    child: Text(
                      "Clear All",
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFF4F46E5),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _searchHistory.length,
              itemBuilder: (context, index) {
                return ListTile(
                  leading: const Icon(Icons.history),
                  title: Text(
                    _searchHistory[index],
                    style: GoogleFonts.poppins(fontSize: 14),
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => _removeSearchHistoryItem(index),
                  ),
                  onTap: () {
                    _searchController.text = _searchHistory[index];
                    _saveSearchQuery(_searchHistory[index]);
                    _fetchSearchResults(_searchHistory[index]);
                  },
                );
              },
            ),
          ],
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text(
              "Popular Suggestions",
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _suggestions.length,
            itemBuilder: (context, index) {
              return ListTile(
                leading: const Icon(Icons.search),
                title: Text(
                  _suggestions[index],
                  style: GoogleFonts.poppins(fontSize: 14),
                ),
                onTap: () {
                  _searchController.text = _suggestions[index];
                  _saveSearchQuery(_suggestions[index]);
                  _fetchSearchResults(_suggestions[index]);
                },
              );
            },
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }
}