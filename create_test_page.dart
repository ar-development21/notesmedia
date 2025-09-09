import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:http/http.dart' as http;

// --- DATA MODELS FOR THE API RESPONSE ---
class Chapter {
  final String name;
  final String? label;

  Chapter({required this.name, this.label});

  factory Chapter.fromJson(Map<String, dynamic> json) {
    return Chapter(
      name: json['chapter_name'] as String,
      label: json['label'] as String?,
    );
  }
}

class Unit {
  final String name;
  final List<Chapter> chapters;

  Unit({required this.name, required this.chapters});

  factory Unit.fromJson(Map<String, dynamic> json) {
    var chaptersList = json['chapters'] as List;
    List<Chapter> chapters =
    chaptersList.map((i) => Chapter.fromJson(i)).toList();
    return Unit(
      name: json['unit_name'] as String,
      chapters: chapters,
    );
  }
}

class Subject {
  final String name;
  final List<Unit> units;

  Subject({required this.name, required this.units});

  factory Subject.fromJson(Map<String, dynamic> json) {
    var unitsList = json['units'] as List;
    List<Unit> units = unitsList.map((i) => Unit.fromJson(i)).toList();
    return Subject(
      name: json['subject_name'] as String,
      units: units,
    );
  }
}

class CreateTestPage extends StatefulWidget {
  const CreateTestPage({super.key});

  @override
  State<CreateTestPage> createState() => _CreateTestPageState();
}

class _CreateTestPageState extends State<CreateTestPage> {
  late final PageController _pageController;
  int _currentStage = 1;

  // --- API & DATA STATE ---
  late Future<List<Subject>> _syllabusFuture;
  List<Subject> _allSubjects = [];
  final Map<String, bool> _subjectExpansionState = {};

  // --- UI & TEST CONFIGURATION STATE ---
  final List<String> _selectedSubjects = [];
  int _questionsPerSubject = 0;
  int _durationMinutes = 0;
  bool _excludeOutOfSyllabus = false;
  final Map<String, Map<String, List<String>>> _selectedChapters = {};

  // Helper map for subject icons and colors
  final Map<String, Map<String, dynamic>> _subjectUIData = {
    'Physics': {
      'icon': 'https://cdn-icons-png.flaticon.com/128/2497/2497631.png',
      'iconColor': const Color(0xFFE3F2FD),
    },
    'Chemistry': {
      'icon': 'https://cdn-icons-png.flaticon.com/128/472/472309.png',
      'iconColor': const Color(0xFFE8F5E9),
    },
    'Mathematics': {
      'icon': 'https://cdn-icons-png.flaticon.com/128/7378/7378274.png',
      'iconColor': const Color(0xFFF3E5F5),
    },
  };

  // Dynamically calculated total questions
  int get _totalQuestions => _selectedSubjects.length * _questionsPerSubject;

  // --- API & CONTROLLER LIFECYCLE ---
  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _syllabusFuture = _fetchAndSetData();
  }

  Future<List<Subject>> fetchSyllabusData() async {
    final response = await http
        .get(Uri.parse('https://notesmedia.in/api/create_mock_test'));

    if (response.statusCode == 200) {
      List<dynamic> data = jsonDecode(response.body);
      if (data.isNotEmpty) {
        var subjectsList = data[0]['subjects'] as List;
        return subjectsList.map((s) => Subject.fromJson(s)).toList();
      } else {
        throw Exception('API returned empty data.');
      }
    } else {
      throw Exception('Failed to load syllabus from the API.');
    }
  }

  Future<List<Subject>> _fetchAndSetData() async {
    final subjects = await fetchSyllabusData();
    if (mounted) {
      setState(() {
        _allSubjects = subjects;
        for (var subject in _allSubjects) {
          _selectedChapters.putIfAbsent(subject.name, () => {});
          // ✨ CHANGE: Hide units by default
          _subjectExpansionState[subject.name] = false;
        }
      });
    }
    return subjects;
  }

  void _retryFetch() {
    setState(() {
      _syllabusFuture = _fetchAndSetData();
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  // --- CORE LOGIC METHODS ---
  void _selectSubject(String subject) {
    setState(() {
      if (_selectedSubjects.contains(subject)) {
        _selectedSubjects.remove(subject);
        _selectedChapters[subject] = {};
      } else {
        _selectedSubjects.add(subject);
      }
      _durationMinutes = _totalQuestions * 2;
    });
    _updatePreview();
  }

  void _selectQuestionsPerSubject(int num) {
    setState(() {
      _questionsPerSubject = num;
      _durationMinutes = _totalQuestions * 2;
    });
    _updatePreview();
  }

  void _adjustTime(int minutes) {
    setState(() {
      _durationMinutes = (_durationMinutes + minutes).clamp(10, 180);
    });
    _updatePreview();
  }

  void _toggleUnit(String subjectName, String unitName, bool isChecked) {
    setState(() {
      final subject = _allSubjects.firstWhere((s) => s.name == subjectName);
      final unit = subject.units.firstWhere((u) => u.name == unitName);
      if (isChecked) {
        _selectedChapters[subjectName]![unitName] =
            unit.chapters.map((c) => c.name).toList();
      } else {
        _selectedChapters[subjectName]![unitName] = [];
      }
    });
    _updatePreview();
  }

  void _toggleChapter(
      String subject, String unit, String chapter, bool isChecked) {
    setState(() {
      _selectedChapters[subject]!.putIfAbsent(unit, () => []);
      if (isChecked) {
        if (!_selectedChapters[subject]![unit]!.contains(chapter)) {
          _selectedChapters[subject]![unit]!.add(chapter);
        }
      } else {
        _selectedChapters[subject]![unit]!.remove(chapter);
      }
    });
    _updatePreview();
  }

  // ✨ NEW: Helper function to check if all chapters in a unit are selected
  bool _isUnitFullySelected(String subjectName, Unit unit) {
    final selectedChaptersInUnit =
        _selectedChapters[subjectName]?[unit.name] ?? [];
    if (unit.chapters.isEmpty) return false;
    return selectedChaptersInUnit.length == unit.chapters.length;
  }

  void _toggleSyllabus() {
    setState(() {
      _excludeOutOfSyllabus = !_excludeOutOfSyllabus;
    });
  }

  // --- NAVIGATION & VALIDATION ---
  void _animateToPage(int page) {
    _pageController.animateToPage(
      page,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeInOutCubic,
    );
  }

  void _nextStage(BuildContext context) {
    if (_currentStage == 1 && _selectedSubjects.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one subject')),
      );
      return;
    }
    if (_currentStage == 2 && _questionsPerSubject == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select the number of questions')),
      );
      return;
    }
    if (_currentStage == 4) {
      bool hasChapters = _selectedSubjects.any((subject) =>
          _selectedChapters[subject]!
              .values
              .any((chapters) => chapters.isNotEmpty));
      if (!hasChapters) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Please select at least one chapter per subject')),
        );
        return;
      }
    }

    if (_currentStage < 4) {
      _animateToPage(_currentStage);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Creating test with ${_selectedSubjects.join(', ')} - $_totalQuestions questions for $_durationMinutes minutes.',
          ),
        ),
      );
    }
  }

  void _prevStage() {
    if (_currentStage > 1) {
      _animateToPage(_currentStage - 2);
    }
  }

  void _jumpToStage(int stage, BuildContext context) {
    if (stage == _currentStage) return;

    if (stage > 1 && _selectedSubjects.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one subject first')),
      );
      return;
    }
    if (stage > 2 && _questionsPerSubject == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Please select the number of questions first')),
      );
      return;
    }

    _animateToPage(stage - 1);
  }

  void _updatePreview() {
    setState(() {});
  }

  // --- UI HELPER WIDGETS ---
  Widget _buildInfoItem(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: isDarkMode ? Colors.grey[400] : Colors.grey[700], size: 16),
        const SizedBox(width: 6),
        Text(
          text,
          style: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: isDarkMode ? Colors.grey[300] : Colors.grey[800],
          ),
        ),
      ],
    );
  }

  Widget _buildSubjectPreviewPill(String subjectName) {
    final uiData = _subjectUIData[subjectName] ?? {};
    final iconUrl = uiData['icon'] as String? ?? '';
    final iconColor = uiData['iconColor'] as Color? ?? Color(subjectName.hashCode | 0xFF000000).withOpacity(1.0);

    return Container(
      padding: const EdgeInsets.only(left: 6, right: 12, top: 6, bottom: 6),
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF2C2C3E) : Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 12,
            backgroundColor: iconColor.withOpacity(0.2),
            child: Image.network(
              iconUrl,
              width: 14,
              height: 14,
              errorBuilder: (context, error, stackTrace) =>
              const Icon(Icons.science, size: 14, color: Colors.grey),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            subjectName.length > 4 ? '${subjectName.substring(0, 4)}..' : subjectName,
            style: GoogleFonts.inter(
              fontWeight: FontWeight.w600,
              fontSize: 14,
              color: isDarkMode ? Colors.white : darkColor,
            ),
          ),
        ],
      ),
    );
  }

  // ✨ UPDATED: Chapter chip is now always selectable and handles any label
  Widget _buildChapterChip({
    required Chapter chapter,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final bool hasLabel = chapter.label != null && chapter.label!.isNotEmpty;

    // --- Label style ---
    String? labelText;
    Color labelColor = Colors.grey;
    Color labelBg = Colors.grey.shade200;

    if (hasLabel) {
      final label = chapter.label!.toLowerCase();
      if (label == 'removed') {
        labelText = 'Removed';
        labelColor = Colors.red.shade600;
        labelBg = Colors.red.shade50;
      } else if (label == 'reduced') {
        labelText = 'Reduced';
        labelColor = Colors.orange.shade600;
        labelBg = Colors.orange.shade50;
      } else {
        labelText = chapter.label![0].toUpperCase() + chapter.label!.substring(1);
        labelColor = Colors.blueGrey.shade600;
        labelBg = Colors.blueGrey.shade50;
      }
    }

    return LayoutBuilder(builder: (context, constraints) {
      final chipWidth = (constraints.maxWidth / 2) - 8;

      return GestureDetector(
        onTap: onTap,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: chipWidth,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: isSelected
                    ? primaryColor.withOpacity(0.1)
                    : (isDarkMode ? darkColor : Colors.white),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected
                      ? primaryColor
                      : (isDarkMode ? Colors.grey[700]! : Colors.grey[300]!),
                  width: isSelected ? 1.5 : 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.02),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  )
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      chapter.name,
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.w500,
                        color: isDarkMode ? Colors.white : darkColor,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (isSelected) ...[
                    const SizedBox(width: 8),
                    Icon(Icons.check_circle, color: primaryColor, size: 20),
                  ]
                ],
              ),
            ),

            // --- Label badge ---
            if (labelText != null)
              Positioned(
                top: -8,
                left: 8,
                child: Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: labelBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: labelColor.withOpacity(0.2)),
                  ),
                  child: Text(
                    labelText,
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: labelColor,
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    });
  }

  Widget _buildQuestionChip({required int count, required bool isSelected}) {
    return GestureDetector(
      onTap: () => _selectQuestionsPerSubject(count),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: isSelected ? primaryColor : (isDarkMode ? darkColor : Colors.white),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? primaryColor : (isDarkMode ? Colors.grey[700]! : Colors.grey[300]!),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '$count Qs',
              style: GoogleFonts.inter(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: isSelected ? Colors.white : (isDarkMode ? Colors.white : darkColor),
              ),
            ),
            if (isSelected)
              const Icon(Icons.check_circle, color: Colors.white, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildTimeAdjustButton(String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Row(
          children: [
            Icon(
              label.startsWith('-') ? Icons.remove : Icons.add,
              size: 16,
              color: Colors.grey[700],
            ),
            const SizedBox(width: 4),
            Text(
              label.replaceAll(RegExp(r'[+-]'), ''),
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.grey[700],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- STAGE-SPECIFIC BUILD METHODS ---
  late double screenWidth;
  late double padding;
  late Color primaryColor;
  late Color darkColor;
  late bool isDarkMode;

  Widget _buildSubjectsStage(List<Subject> subjects) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(padding, 0, padding, 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Select your subjects',
            style: GoogleFonts.inter(fontSize: 24, fontWeight: FontWeight.bold, color: isDarkMode ? Colors.white : darkColor),
          ),
          const SizedBox(height: 8),
          Text(
            'Choose at least one subject to continue',
            style: GoogleFonts.inter(fontSize: 14, color: Colors.grey[600]),
          ),
          const SizedBox(height: 16),
          ...subjects.map((subject) {
            final isSelected = _selectedSubjects.contains(subject.name);
            final uiData = _subjectUIData[subject.name] ?? {};
            return GestureDetector(
              onTap: () => _selectSubject(subject.name),
              child: Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  border: Border.all(
                    color: isSelected ? primaryColor : const Color(0xFFE2E8F0),
                    width: isSelected ? 3 : 1.5,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  color: isSelected ? const Color(0xFFF0F4FF) : (isDarkMode ? darkColor : Colors.white),
                  boxShadow: [
                    BoxShadow(
                      color: isSelected ? primaryColor.withOpacity(0.2) : Colors.black.withOpacity(0.05),
                      blurRadius: 12,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: uiData['iconColor'] ?? Colors.grey[200],
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Image.network(
                        uiData['icon'] ?? '',
                        width: 32,
                        height: 32,
                        errorBuilder: (context, error, stackTrace) =>
                        const Icon(Icons.subject, color: Colors.grey, size: 32),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        subject.name,
                        style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w700, color: isDarkMode ? Colors.white : darkColor),
                      ),
                    ),
                    if (isSelected)
                      Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(color: primaryColor, shape: BoxShape.circle),
                        child: const Icon(Icons.check, color: Colors.white, size: 16),
                      ),
                  ],
                ),
              ),
            );
          }).toList(),
        ],
      ),
    );
  }

  Widget _buildQuestionsStage() {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(padding, 0, padding, 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Choose number of Qs per subject',
            style: GoogleFonts.inter(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: isDarkMode ? Colors.white : darkColor,
            ),
          ),
          const SizedBox(height: 24),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 2.5,
            children: [5, 10, 15, 20, 25, 30].map((num) {
              return _buildQuestionChip(
                count: num,
                isSelected: _questionsPerSubject == num,
              );
            }).toList(),
          ),
          const SizedBox(height: 24),
          if (_totalQuestions > 0)
            Center(
              child: Text(
                'Total Questions: $_totalQuestions',
                style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: isDarkMode ? Colors.grey[300] : Colors.grey[700],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDurationStage() {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(padding, 0, padding, 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Set test duration',
            style: GoogleFonts.inter(fontSize: 24, fontWeight: FontWeight.bold, color: isDarkMode ? Colors.white : darkColor),
          ),
          const SizedBox(height: 8),
          Text(
            'Adjust the time according to your needs',
            style: GoogleFonts.inter(fontSize: 14, color: Colors.grey[600]),
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: isDarkMode ? darkColor : Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 5))],
            ),
            child: Column(
              children: [
                Text(
                  '$_durationMinutes min',
                  style: GoogleFonts.inter(fontSize: 64, fontWeight: FontWeight.bold, color: primaryColor),
                ),
                const SizedBox(height: 16),
                Text(
                  _totalQuestions > 0 ? 'Recommended time: ${_totalQuestions * 2} minutes' : 'Select questions to see recommended time',
                  style: GoogleFonts.inter(fontSize: 14, color: Colors.grey[600]),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8.0,
                  runSpacing: 8.0,
                  children: [
                    _buildTimeAdjustButton('-10m', () => _adjustTime(-10)),
                    _buildTimeAdjustButton('-5m', () => _adjustTime(-5)),
                    _buildTimeAdjustButton('+5m', () => _adjustTime(5)),
                    _buildTimeAdjustButton('+10m', () => _adjustTime(10)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChaptersStage(List<Subject> allSubjects) {
    final selectedSubjectDetails = allSubjects
        .where((subject) => _selectedSubjects.contains(subject.name))
        .toList();

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(padding, 0, padding, 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Select chapters', style: GoogleFonts.inter(fontSize: 24, fontWeight: FontWeight.bold, color: isDarkMode ? Colors.white : darkColor)),
          const SizedBox(height: 8),
          Text('Choose chapters from each subject (at least 1 per subject)', style: GoogleFonts.inter(fontSize: 14, color: Colors.grey[600])),
          const SizedBox(height: 16),

          ...selectedSubjectDetails.map((subject) {
            final totalSelected = _selectedChapters[subject.name]
                ?.values
                .fold(0, (sum, list) => sum + list.length) ?? 0;

            final bool isExpanded = _subjectExpansionState[subject.name] ?? false;

            return Container(
              margin: const EdgeInsets.only(bottom: 24),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDarkMode ? darkColor : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: isDarkMode ? Colors.grey[800]! : Colors.grey[200]!),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 16,
                        backgroundColor: (_subjectUIData[subject.name]?['iconColor'] as Color? ?? Colors.grey).withOpacity(0.2),
                        child: Image.network(_subjectUIData[subject.name]?['icon'] as String? ?? '', width: 18, height: 18),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(subject.name, style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.bold, color: isDarkMode ? Colors.white : darkColor)),
                          Text('$totalSelected Chapters selected', style: GoogleFonts.inter(fontSize: 13, color: Colors.grey[600])),
                        ],
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: () {
                          setState(() {
                            _subjectExpansionState[subject.name] = !isExpanded;
                          });
                        },
                        child: Text(isExpanded ? 'HIDE UNITS' : 'SHOW UNITS'),
                      ),
                    ],
                  ),
                  AnimatedCrossFade(
                    duration: const Duration(milliseconds: 300),
                    firstChild: const SizedBox(width: double.infinity),
                    secondChild: Column(
                      children: [
                        const Divider(height: 24),
                        ...subject.units.map((unit) {
                          final selectedInUnit = _selectedChapters[subject.name]?[unit.name]?.length ?? 0;
                          final totalInUnit = unit.chapters.length;
                          // ✨ NEW: Determine checkbox state
                          final bool isUnitSelected = _isUnitFullySelected(subject.name, unit);

                          return ExpansionTile(
                            // ✨ CHANGE: Start with chapters collapsed
                            initiallyExpanded: false,
                            tilePadding: EdgeInsets.zero,
                            // ✨ UPDATED: Title now includes a Checkbox
                            title: Row(
                              children: [
                                Checkbox(
                                  value: isUnitSelected,
                                  onChanged: (bool? value) {
                                    if (value != null) {
                                      _toggleUnit(subject.name, unit.name, value);
                                    }
                                  },
                                  activeColor: primaryColor,
                                ),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(unit.name, style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w600, color: isDarkMode ? Colors.white : darkColor)),
                                      Text('$selectedInUnit/$totalInUnit Chapters selected', style: GoogleFonts.inter(fontSize: 13, color: Colors.grey[500])),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            children: [
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 16.0),
                                child: Wrap(
                                  spacing: 12,
                                  runSpacing: 16,
                                  children: unit.chapters.map((chapter) {
                                    final isSelected = _selectedChapters[subject.name]?[unit.name]?.contains(chapter.name) ?? false;
                                    return _buildChapterChip(
                                      chapter: chapter,
                                      isSelected: isSelected,
                                      onTap: () => _toggleChapter(subject.name, unit.name, chapter.name, !isSelected),
                                    );
                                  }).toList(),
                                ),
                              ),
                            ],
                          );
                        }).toList(),
                      ],
                    ),
                    crossFadeState: isExpanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
                  ),
                ],
              ),
            );
          }).toList(),
        ],
      ),
    );
  }

  // --- MAIN BUILD METHOD ---
  @override
  Widget build(BuildContext context) {
    isDarkMode = Theme.of(context).brightness == Brightness.dark;
    primaryColor = const Color(0xFF4361EE);
    darkColor = const Color(0xFF1E1E2C);
    screenWidth = MediaQuery.of(context).size.width;
    padding = screenWidth > 600 ? 32.0 : 16.0;

    return Scaffold(
      backgroundColor: isDarkMode ? darkColor : const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text('Create a Test', style: GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.bold, color: isDarkMode ? Colors.white : darkColor)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Row(
              children: [
                const Icon(Icons.close, color: Colors.red, size: 20),
                const SizedBox(width: 4),
                Text(
                  'EXIT',
                  style: GoogleFonts.inter(
                    color: Colors.red,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.all(padding),
            child: Column(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 400),
                  curve: Curves.easeInOutCubic,
                  height: 6,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2E8F0),
                    borderRadius: BorderRadius.circular(3),
                  ),
                  child: FractionallySizedBox(
                    // ✨ FIX: Align progress bar to the left
                    alignment: Alignment.centerLeft,
                    widthFactor: _currentStage / 4,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [primaryColor, const Color(0xFF3A0CA3)],
                        ),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                ).animate().fadeIn(duration: 500.ms),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: ['Subjects', 'Questions', 'Duration', 'Chapters']
                      .asMap()
                      .entries
                      .map((entry) {
                    final index = entry.key;
                    final label = entry.value;
                    final isCurrent = index + 1 == _currentStage;
                    return GestureDetector(
                      onTap: () => _jumpToStage(index + 1, context),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4.0),
                        child: Text(
                          label,
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight:
                            isCurrent ? FontWeight.bold : FontWeight.normal,
                            color: isCurrent ? primaryColor : Colors.grey,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Subject>>(
              future: _syllabusFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.error_outline, color: Colors.red, size: 50),
                          const SizedBox(height: 16),
                          Text('Failed to Load Syllabus', style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w600)),
                          const SizedBox(height: 8),
                          Text(
                            'Please check your internet connection and try again.',
                            style: GoogleFonts.inter(color: Colors.grey[600]),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 20),
                          ElevatedButton.icon(
                            onPressed: _retryFetch,
                            icon: const Icon(Icons.refresh),
                            label: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                if (snapshot.hasData) {
                  final subjects = snapshot.data!;
                  return PageView(
                    controller: _pageController,
                    physics: const NeverScrollableScrollPhysics(),
                    onPageChanged: (page) {
                      if (mounted) setState(() => _currentStage = page + 1);
                      _updatePreview();
                    },
                    children: [
                      _buildSubjectsStage(subjects),
                      _buildQuestionsStage(),
                      _buildDurationStage(),
                      _buildChaptersStage(subjects),
                    ],
                  );
                }
                return const Center(child: Text("Something went wrong."));
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        padding: EdgeInsets.fromLTRB(padding, padding, padding, padding + MediaQuery.of(context).viewPadding.bottom),
        decoration: BoxDecoration(
            color: isDarkMode
                ? darkColor.withOpacity(0.95)
                : Colors.white.withOpacity(0.95),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 10,
                offset: const Offset(0, -5),
              ),
            ],
            borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(24),
                topRight: Radius.circular(24)
            )
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDarkMode ? const Color(0xFF2C2C3E) : const Color(0xFFF0F2F5),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Test Preview',
                        style: GoogleFonts.inter(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: isDarkMode ? Colors.white.withOpacity(0.9) : darkColor,
                        ),
                      ),
                      Row(
                        children: [
                          if (_totalQuestions > 0)
                            _buildInfoItem(Icons.help_outline, '$_totalQuestions Qs'),
                          if (_totalQuestions > 0 && _durationMinutes > 0)
                            const SizedBox(width: 16),
                          if (_durationMinutes > 0)
                            _buildInfoItem(Icons.timer_outlined, '$_durationMinutes Mins'),
                        ],
                      )
                    ],
                  ),
                  if (_selectedSubjects.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _selectedSubjects
                          .map((subject) => _buildSubjectPreviewPill(subject))
                          .toList(),
                    )
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _currentStage == 1 ? null : _prevStage,
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: primaryColor, width: 2),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 14),
                      backgroundColor: Colors.transparent,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.arrow_back,
                            color: _currentStage == 1 ? Colors.grey : primaryColor, size: 16),
                        const SizedBox(width: 8),
                        Text(
                          'Previous',
                          style: GoogleFonts.inter(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: _currentStage == 1 ? Colors.grey : primaryColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _nextStage(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 14),
                      elevation: 5,
                      shadowColor: primaryColor.withOpacity(0.3),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _currentStage == 4 ? 'Create Test' : 'Next',
                          style: GoogleFonts.inter(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          _currentStage == 4
                              ? Icons.check_circle
                              : Icons.arrow_forward,
                          size: 16,
                          color: Colors.white,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}