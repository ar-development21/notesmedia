import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'login_page.dart'; // Make sure you have this file for the login page

// Data model for an onboarding slide
class OnboardingSlide {
  final String title;
  final String description;
  final IconData icon;
  final Color color;

  OnboardingSlide({
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
  });
}

// List of slides with updated icons and colors
final List<OnboardingSlide> slides = [
  OnboardingSlide(
    icon: Icons.school_rounded,
    color: const Color(0xFF6366F1), // Indigo
    title: 'Welcome to NotesMedia',
    description:
    'A smart way to access BCA & B.Tech notes, old papers, and study resources anytime, anywhere.',
  ),
  OnboardingSlide(
    icon: Icons.lightbulb_outline_rounded,
    color: const Color(0xFFF59E0B), // Amber
    title: 'Learn Smarter',
    description:
    'Get structured study material, easy explanations, and resources that help you focus on what matters most.',
  ),
  OnboardingSlide(
    icon: Icons.people_alt_rounded,
    color: const Color(0xFF10B981), // Emerald
    title: 'Stay Connected',
    description:
    'Join a growing community of learners, ask doubts, share resources, and grow together.',
  ),
  OnboardingSlide(
    icon: Icons.auto_awesome,
    color: const Color(0xFF8B5CF6), // Violet
    title: 'NotesMedia AI',
    description: 'Your personal study buddy. Solve any doubt with simplified explanations.',
  ),
];

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> with TickerProviderStateMixin {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  double _pageOffset = 0.0;

  late AnimationController _buttonAnimationController;
  late Animation<double> _buttonScaleAnimation;

  @override
  void initState() {
    super.initState();
    _pageController.addListener(() {
      setState(() {
        _pageOffset = _pageController.page ?? 0.0;
        _currentPage = _pageController.page?.round() ?? 0;
      });
    });

    _buttonAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );

    _buttonScaleAnimation = Tween<double>(begin: 1.0, end: 0.95).animate(
      CurvedAnimation(parent: _buttonAnimationController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    _buttonAnimationController.dispose();
    super.dispose();
  }

  void _finishOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('hasSeenOnboarding', true);
    if (mounted) {
      Navigator.pushReplacement(
        context,
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) => const LoginPage(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
        ),
      );
    }
  }

  void _onButtonPressed() {
    _buttonAnimationController.forward().then((_) {
      _buttonAnimationController.reverse();
      if (_currentPage < slides.length - 1) {
        _pageController.nextPage(
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeInOutCubic,
        );
      } else {
        _finishOnboarding();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    // Interpolate background color for a smooth transition
    final ColorTween colorTween = ColorTween(
      begin: slides[_pageOffset.floor() % slides.length].color,
      end: slides[_pageOffset.ceil() % slides.length].color,
    );
    final double t = _pageOffset - _pageOffset.floor();
    final Color backgroundColor = colorTween.transform(t)!;

    return Scaffold(
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        color: backgroundColor,
        child: SafeArea(
          child: Column(
            children: [
              // Skip Button
              Align(
                alignment: Alignment.topRight,
                child: TextButton(
                  onPressed: _finishOnboarding,
                  child: Text(
                    'Skip',
                    style: GoogleFonts.poppins(
                      color: Colors.white.withOpacity(0.8),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
              // PageView for slides
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: slides.length,
                  itemBuilder: (context, index) {
                    // Calculate distortion for parallax effect
                    double distortion = 1.0;
                    if (_pageController.position.haveDimensions) {
                      distortion = (_pageOffset - index).abs();
                      distortion = 1 - (distortion.clamp(0.0, 1.0) * 0.4);
                    }

                    return SlideItem(
                      slide: slides[index],
                      distortion: distortion,
                    );
                  },
                ),
              ),
              // Bottom Controls (Indicator and Next Button)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    PageIndicator(
                      itemCount: slides.length,
                      currentPage: _currentPage,
                    ),
                    ScaleTransition(
                      scale: _buttonScaleAnimation,
                      child: GestureDetector(
                        onTap: _onButtonPressed,
                        child: Container(
                          padding: const EdgeInsets.all(20),
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white,
                          ),
                          child: Center(
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 200),
                              transitionBuilder: (child, animation) {
                                return ScaleTransition(scale: animation, child: child);
                              },
                              child: Icon(
                                _currentPage == slides.length - 1
                                    ? Icons.check_rounded
                                    : Icons.arrow_forward_ios_rounded,
                                key: ValueKey<int>(_currentPage),
                                color: backgroundColor,
                                size: 24,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Widget for each individual slide with parallax animation
class SlideItem extends StatelessWidget {
  final OnboardingSlide slide;
  final double distortion;

  const SlideItem({
    super.key,
    required this.slide,
    required this.distortion,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Transform.scale(
            scale: distortion,
            child: Icon(
              slide.icon,
              size: 150,
              color: Colors.white.withOpacity(0.9),
            ),
          ),
          const SizedBox(height: 60),
          Transform.translate(
            offset: Offset(0, 50 * (1 - distortion)),
            child: Opacity(
              opacity: distortion,
              child: Text(
                slide.title,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Transform.translate(
            offset: Offset(0, 70 * (1 - distortion)),
            child: Opacity(
              opacity: distortion,
              child: Text(
                slide.description,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w400,
                  color: Colors.white.withOpacity(0.8),
                  height: 1.5,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Widget for the animated page indicator dots
class PageIndicator extends StatelessWidget {
  final int itemCount;
  final int currentPage;

  const PageIndicator({
    super.key,
    required this.itemCount,
    required this.currentPage,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(
        itemCount,
            (index) => AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          height: 8,
          width: currentPage == index ? 24 : 8,
          decoration: BoxDecoration(
            color: currentPage == index
                ? Colors.white
                : Colors.white.withOpacity(0.5),
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }
}