import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'ai_page.dart';
import 'search_page.dart';
import 'notification_page.dart';
import 'course_topics_page.dart';
import 'create_test_page.dart';
import 'preference_provider.dart'; // Import the provider

class HomeContent extends StatelessWidget {
  const HomeContent({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: const _HomeContentView(),
    );
  }
}

class _HomeContentView extends StatefulWidget {
  const _HomeContentView();

  @override
  State<_HomeContentView> createState() => _HomeContentViewState();
}

class _HomeContentViewState extends State<_HomeContentView> with TickerProviderStateMixin {
  List<dynamic> _apiData = [];
  bool _isLoading = true;
  bool _hasError = false;
  bool _isUnsupportedPreference = false;
  String? _selectedPreference;
  String? _lastCheckedPreference;

  late AnimationController _listAnimationController;
  late AnimationController _shimmerController;

  final Map<String, IconData> _iconMap = {
    'computer': Icons.computer_rounded,
    'engineering': Icons.engineering_rounded,
    'book': Icons.book_rounded,
    'school': Icons.school_rounded,
    'storage': Icons.storage_rounded,
    'code': Icons.code_rounded,
    'data_object': Icons.data_object_rounded,
    'settings': Icons.settings_rounded,
    'image': Icons.image_rounded,
    'security': Icons.security_rounded,
    'network_check': Icons.network_check_rounded,
    'perm_media': Icons.perm_media_rounded,
    'account_balance': Icons.account_balance_rounded,
    'cloud': Icons.cloud_rounded,
    'phone_iphone': Icons.phone_iphone_rounded,
    'shopping_cart': Icons.shopping_cart_rounded,
    'chat': Icons.chat_rounded,
    'table_chart': Icons.table_chart_rounded,
    'web': Icons.web_rounded,
    'android': Icons.android_rounded,
  };

  @override
  void initState() {
    super.initState();
    _listAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final currentPreference = Provider.of<PreferenceProvider>(context).userPreference;

    if (currentPreference != _lastCheckedPreference) {
      _lastCheckedPreference = currentPreference;
      _selectedPreference = currentPreference;
      _loadPreferencesAndFetchData();
    }
  }

  @override
  void dispose() {
    _listAnimationController.dispose();
    _shimmerController.dispose();
    super.dispose();
  }

  Future<void> _checkAndShowPreferenceDialog() async {
    final prefs = await SharedPreferences.getInstance();
    final userPreference = prefs.getString('userPreference');
    final isFirstLaunch = userPreference == null || userPreference.isEmpty;
    if (isFirstLaunch && mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _showPreferenceDialog(context);
        }
      });
    }
  }

  Future<void> _loadPreferencesAndFetchData() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _hasError = false;
      _isUnsupportedPreference = false;
    });
    _listAnimationController.reset();

    if (_selectedPreference != null) {
      await _fetchApiData();
    } else {
      _checkAndShowPreferenceDialog();
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _fetchApiData() async {
    if (_selectedPreference == null) {
      if (mounted) setState(() => _hasError = true);
      return;
    }

    if (_selectedPreference == 'B.C.A' || _selectedPreference == 'B.Tech') {
      const apiUrl = 'https://notesmedia.in/api/get_courses';
      try {
        final response = await http.get(Uri.parse(apiUrl));
        if (mounted) {
          if (response.statusCode == 200) {
            final jsonData = jsonDecode(response.body);
            if (jsonData['status'] == 'success') {
              setState(() => _apiData = jsonData['data']);
              _listAnimationController.forward();
            } else {
              setState(() => _hasError = true);
            }
          } else {
            setState(() => _hasError = true);
          }
        }
      } catch (e) {
        if (mounted) setState(() => _hasError = true);
      }
    } else {
      _isUnsupportedPreference = !(_selectedPreference == 'JEE Main');
      _apiData = [];
      _listAnimationController.forward();
    }

    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _showPreferenceDialog(BuildContext context) async {
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return PreferenceDialog(
          onPreferenceSaved: () {
            final newPreference = Provider.of<PreferenceProvider>(context, listen: false).userPreference;
            setState(() {
              _selectedPreference = newPreference;
              _lastCheckedPreference = newPreference;
            });
            _loadPreferencesAndFetchData();
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(context),
          Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildFeaturedContentTitle(context),
                const SizedBox(height: 20),
                _buildBodyContent(context),
                const SizedBox(height: 30),
                _buildProgressSection(context),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDarkMode
              ? [const Color(0xFF312E81), const Color(0xFF1E1B4B)]
              : [const Color(0xFF6366F1), const Color(0xFF4F46E5)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(30),
          bottomRight: Radius.circular(30),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Image.asset(
                    'assets/images/logo.png',
                    width: 30,
                    height: 30,
                    errorBuilder: (context, error, stackTrace) =>
                    const Icon(Icons.error, color: Colors.white),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    "NotesMedia",
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const AIPage()),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.white70),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.auto_awesome, color: Colors.white, size: 18),
                          const SizedBox(width: 6),
                          Text(
                            "AI",
                            style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.notifications_none_rounded, color: Colors.white),
                    onPressed: () => Navigator.push(
                        context, MaterialPageRoute(builder: (context) => const NotificationPage())),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 25),
          Text(
            "Hello, Student 👋",
            style: GoogleFonts.poppins(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "What would you like to learn today?",
            style: GoogleFonts.poppins(
              color: Colors.white.withOpacity(0.9),
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 20),
          _buildSearchField(context),
        ],
      ),
    );
  }

  Widget _buildSearchField(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const SearchPage())),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.15), borderRadius: BorderRadius.circular(12)),
        child: Row(
          children: [
            const Icon(Icons.search, color: Colors.white70, size: 22),
            const SizedBox(width: 12),
            Text("Search courses, notes...",
                style: GoogleFonts.poppins(color: Colors.white70, fontSize: 15)),
          ],
        ),
      ),
    );
  }

  Widget _buildFeaturedContentTitle(BuildContext context) {
    String title = "Featured Courses";
    if (_selectedPreference == "JEE Main") {
      title = "JEE Exam Prep";
    }
    return Text(title,
        style: GoogleFonts.poppins(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).textTheme.bodyLarge!.color));
  }

  Widget _buildBodyContent(BuildContext context) {
    if (_isLoading) return _buildShimmerLoading();
    if (_hasError) return _buildErrorState(context);
    if (_selectedPreference == "JEE Main") return _buildJeePrepCard(context);
    if (_apiData.isEmpty) return _buildEmptyState(context);
    return _buildCourseList();
  }

  Widget _buildCourseList() {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _apiData.length,
      itemBuilder: (context, index) {
        final item = _apiData[index];
        final iconData = _iconMap[item['icon_name']] ?? Icons.book_rounded;
        final animation = Tween<double>(begin: 0.0, end: 1.0).animate(
          CurvedAnimation(
            parent: _listAnimationController,
            curve: Interval((1 / _apiData.length) * index, 1.0, curve: Curves.easeOut),
          ),
        );
        return AnimatedBuilder(
          animation: _listAnimationController,
          builder: (context, child) {
            return FadeTransition(
              opacity: animation,
              child: Transform.translate(
                offset: Offset(0.0, 50 * (1.0 - animation.value)),
                child: child,
              ),
            );
          },
          child: _buildCourseListItem(context, item, iconData),
        );
      },
    );
  }

  Widget _buildCourseListItem(BuildContext context, dynamic item, IconData iconData) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: isDarkMode ? Colors.grey[800]! : Colors.grey[200]!),
      ),
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => CourseTopicsPage(
              courseId: item['id'],
              courseName: item['course_name'],
            ),
          ),
        ),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: Theme.of(context).primaryColor.withOpacity(0.1),
                child: Icon(iconData, size: 28, color: Theme.of(context).primaryColor),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item['course_name'],
                      style: GoogleFonts.poppins(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).textTheme.bodyLarge!.color),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item['short_description'].isEmpty
                          ? "Tap to explore this course"
                          : item['short_description'],
                      style: GoogleFonts.poppins(fontSize: 13, color: Colors.grey[600]),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.arrow_forward_ios_rounded, size: 16, color: Colors.grey[400]),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildJeePrepCard(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: InkWell(
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const CreateTestPage())),
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: LinearGradient(
              colors: [Theme.of(context).primaryColor, const Color(0xFF6366F1)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Row(
            children: [
              const Icon(Icons.checklist_rtl_rounded, color: Colors.white, size: 40),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Create Your Own Test",
                        style: GoogleFonts.poppins(
                            fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                    const SizedBox(height: 4),
                    Text("Practice with customized mock tests.",
                        style: GoogleFonts.poppins(
                            fontSize: 14, color: Colors.white.withOpacity(0.9))),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildShimmerLoading() {
    return AnimatedBuilder(
      animation: _shimmerController,
      builder: (context, child) {
        final gradient = LinearGradient(
          colors: [Colors.grey[200]!, Colors.grey[300]!, Colors.grey[200]!],
          stops: const [0.1, 0.5, 0.9],
          begin: const Alignment(-1.0, -0.3),
          end: const Alignment(1.0, 0.3),
          tileMode: TileMode.clamp,
          transform: _SlidingGradientTransform(percent: _shimmerController.value),
        );
        return ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (bounds) => gradient.createShader(bounds),
          child: child,
        );
      },
      child: Column(
        children: List.generate(3, (index) => _buildShimmerPlaceholder()),
      ),
    );
  }

  Widget _buildShimmerPlaceholder() {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(width: double.infinity, height: 16, color: Colors.grey[300]),
                const SizedBox(height: 8),
                Container(width: 150, height: 14, color: Colors.grey[300]),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.cloud_off_rounded, size: 60, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              _isUnsupportedPreference ? "Content Coming Soon!" : "Something Went Wrong",
              style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.w600),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              _isUnsupportedPreference
                  ? "We're working hard to bring content for $_selectedPreference."
                  : "We couldn't load the content. Please check your connection.",
              style: GoogleFonts.poppins(color: Colors.grey[600]),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            if (!_isUnsupportedPreference)
              ElevatedButton.icon(
                onPressed: _loadPreferencesAndFetchData,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text("Try Again"),
                style: ElevatedButton.styleFrom(
                  foregroundColor: Colors.white,
                  backgroundColor: Theme.of(context).primaryColor,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off_rounded, size: 60, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text("No Courses Found",
                style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Text("There's no featured content available right now. Please check back later!",
                style: GoogleFonts.poppins(color: Colors.grey[600]),
                textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressSection(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("Your Progress",
            style: GoogleFonts.poppins(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).textTheme.bodyLarge!.color)),
        const SizedBox(height: 15),
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: isDarkMode ? Colors.grey[800]! : Colors.grey[200]!),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              children: [
                Row(
                  children: [
                    SizedBox(
                      width: 70,
                      height: 70,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          CircularProgressIndicator(
                              value: 0.65,
                              strokeWidth: 8,
                              backgroundColor:
                              isDarkMode ? Colors.grey[800] : Colors.grey[200],
                              valueColor:
                              AlwaysStoppedAnimation<Color>(Theme.of(context).primaryColor)),
                          Center(
                              child: Text("65%",
                                  style: GoogleFonts.poppins(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: Theme.of(context).primaryColor))),
                        ],
                      ),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text("Daily Study Goal",
                              style: GoogleFonts.poppins(
                                  fontSize: 16, fontWeight: FontWeight.w600)),
                          const SizedBox(height: 4),
                          Text("You're on track! Keep it up.",
                              style: GoogleFonts.poppins(color: Colors.grey[600])),
                        ],
                      ),
                    ),
                  ],
                ),
                const Divider(height: 40),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildProgressStat(context, "12", "Notes Read", Colors.green),
                    _buildProgressStat(context, "8", "Tests Taken", Colors.blue),
                    _buildProgressStat(context, "75%", "Completion", Colors.orange),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProgressStat(BuildContext context, String value, String label, Color color) {
    return Column(
      children: [
        Text(value,
            style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.bold, color: color)),
        const SizedBox(height: 4),
        Text(label, style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[600])),
      ],
    );
  }
}

class _SlidingGradientTransform extends GradientTransform {
  const _SlidingGradientTransform({required this.percent});

  final double percent;

  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) {
    return Matrix4.translationValues(bounds.width * percent * 2 - bounds.width, 0.0, 0.0);
  }
}

class PreferenceDialog extends StatelessWidget {
  final VoidCallback onPreferenceSaved;

  const PreferenceDialog({super.key, required this.onPreferenceSaved});

  @override
  Widget build(BuildContext context) {
    return _PreferenceDialogView(onPreferenceSaved: onPreferenceSaved);
  }
}

class _PreferenceDialogView extends StatefulWidget {
  final VoidCallback onPreferenceSaved;

  const _PreferenceDialogView({required this.onPreferenceSaved});

  @override
  State<_PreferenceDialogView> createState() => _PreferenceDialogViewState();
}

class _PreferenceDialogViewState extends State<_PreferenceDialogView> with SingleTickerProviderStateMixin {
  String? _selectedPreference;
  bool _showEntranceSubOptions = false;
  bool _showGovtSubOptions = false;
  bool _isSaving = false;
  late AnimationController _animationController;
  late Animation<double> _animation;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _animation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    );
    _loadExistingPreference();
  }

  Future<void> _loadExistingPreference() async {
    final prefs = await SharedPreferences.getInstance();
    final storedPreference = prefs.getString('userPreference');
    if (storedPreference != null && storedPreference.isNotEmpty) {
      setState(() {
        _selectedPreference = storedPreference;
      });
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _savePreferences() async {
    if (_selectedPreference == null) {
      setState(() => _errorMessage = "Please select a preference");
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getInt('userId') ?? 0;

    if (userId == 0) {
      setState(() {
        _errorMessage = "Invalid user ID. Please log in again.";
        _isSaving = false;
      });
      return;
    }

    try {
      final response = await http.post(
        Uri.parse('https://notesmedia.in/api/user/user_preference'),
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer oQtB7vmaH0W8mEuxbx3bWElxIK8jzqDfZvj7md5yXzjz12wwz18baUCgXIkR2RoG",
        },
        body: jsonEncode({
          "user_id": userId,
          "user_preference": _selectedPreference,
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['status'] == true) {
        final newPreference = data['user']['user_preference'] ?? _selectedPreference!;
        if (mounted) {
          await Provider.of<PreferenceProvider>(context, listen: false).updatePreference(newPreference);
        }

        setState(() => _errorMessage = null);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                data['message'] ?? "Preference saved!",
                style: GoogleFonts.poppins(color: Colors.white),
              ),
              backgroundColor: Theme.of(context).primaryColor,
              duration: const Duration(seconds: 2),
            ),
          );
          Navigator.of(context).pop();
          widget.onPreferenceSaved();
        }
      } else {
        setState(() => _errorMessage = data['message'] ?? "Failed to save preference");
      }
    } catch (e) {
      setState(() => _errorMessage = "Error: $e");
    } finally {
      if(mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  void _toggleEntranceSubOptions() {
    setState(() {
      _showEntranceSubOptions = !_showEntranceSubOptions;
      _showGovtSubOptions = false;
      _showEntranceSubOptions ? _animationController.forward() : _animationController.reverse();
    });
  }

  void _toggleGovtSubOptions() {
    setState(() {
      _showGovtSubOptions = !_showGovtSubOptions;
      _showEntranceSubOptions = false;
      _showGovtSubOptions ? _animationController.forward() : _animationController.reverse();
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: Theme.of(context).cardColor,
      contentPadding: const EdgeInsets.all(0),
      content: Container(
        width: double.maxFinite,
        padding: const EdgeInsets.all(20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).primaryColor.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.school,
                  color: Theme.of(context).primaryColor,
                  size: 32,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                "Welcome to NotesMedia!",
                style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).textTheme.bodyLarge!.color,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                "Select your learning preference to personalize your experience:",
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  color: isDarkMode ? Colors.grey[400]! : Colors.grey[600]!,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              if (_errorMessage != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Text(
                    _errorMessage!,
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      color: isDarkMode ? Colors.red[300]! : Colors.red,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              _buildPreferenceOption(
                title: "B.C.A",
                icon: Icons.computer,
              ),
              _buildPreferenceOption(
                title: "B.Tech",
                icon: Icons.engineering,
              ),
              _buildPreferenceOption(
                title: "Entrance Exam",
                icon: Icons.school,
                hasSubOptions: true,
                isExpanded: _showEntranceSubOptions,
                onTap: _toggleEntranceSubOptions,
              ),
              SizeTransition(
                sizeFactor: _animation,
                axisAlignment: -1.0,
                child: _showEntranceSubOptions
                    ? Column(
                  children: [
                    _buildSubPreferenceOption("JEE Main"),
                    _buildSubPreferenceOption("JEE Advance"),
                  ],
                )
                    : const SizedBox.shrink(),
              ),
              _buildPreferenceOption(
                title: "Govt Exam",
                icon: Icons.account_balance,
                hasSubOptions: true,
                isExpanded: _showGovtSubOptions,
                onTap: _toggleGovtSubOptions,
              ),
              SizeTransition(
                sizeFactor: _animation,
                axisAlignment: -1.0,
                child: _showGovtSubOptions
                    ? Column(
                  children: [
                    _buildSubPreferenceOption("RAS"),
                    _buildSubPreferenceOption("SSC"),
                  ],
                )
                    : const SizedBox.shrink(),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _selectedPreference == null || _isSaving ? null : _savePreferences,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).primaryColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: _isSaving
                      ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                      : Text(
                    "Save Preference",
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPreferenceOption({
    required String title,
    required IconData icon,
    bool hasSubOptions = false,
    bool isExpanded = false,
    VoidCallback? onTap,
  }) {
    final isSelected = _selectedPreference == title;
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    return Column(
      children: [
        GestureDetector(
          onTap: hasSubOptions
              ? onTap
              : () {
            setState(() {
              _selectedPreference = isSelected ? null : title;
            });
          },
          child: Container(
            margin: const EdgeInsets.only(bottom: 4),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: isSelected && !hasSubOptions
                  ? Theme.of(context).primaryColor.withOpacity(0.1)
                  : Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected && !hasSubOptions ? Theme.of(context).primaryColor : (isDarkMode ? Colors.grey[700]! : Colors.grey[200]!),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  icon,
                  color: isSelected && !hasSubOptions
                      ? Theme.of(context).primaryColor
                      : isDarkMode
                      ? Colors.grey[400]!
                      : Colors.grey[600]!,
                  size: 24,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      color: Theme.of(context).textTheme.bodyLarge!.color,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                if (hasSubOptions)
                  Icon(
                    isExpanded ? Icons.expand_less : Icons.expand_more,
                    color: isDarkMode ? Colors.grey[400]! : Colors.grey[600]!,
                  )
                else
                  Radio<String>(
                    value: title,
                    groupValue: _selectedPreference,
                    onChanged: (value) {
                      setState(() {
                        _selectedPreference = value;
                      });
                    },
                    activeColor: Theme.of(context).primaryColor,
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSubPreferenceOption(String title) {
    final isSelected = _selectedPreference == title;
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedPreference = isSelected ? null : title;
        });
      },
      child: Container(
        margin: const EdgeInsets.only(left: 16, right: 16, bottom: 4),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? Theme.of(context).primaryColor.withOpacity(0.1) : Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? Theme.of(context).primaryColor : (isDarkMode ? Colors.grey[700]! : Colors.grey[200]!),
          ),
        ),
        child: Row(
          children: [
            const SizedBox(width: 36),
            Expanded(
              child: Text(
                title,
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  color: Theme.of(context).textTheme.bodyLarge!.color,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            Radio<String>(
              value: title,
              groupValue: _selectedPreference,
              onChanged: (value) {
                setState(() {
                  _selectedPreference = value;
                });
              },
              activeColor: Theme.of(context).primaryColor,
            ),
          ],
        ),
      ),
    );
  }
}
