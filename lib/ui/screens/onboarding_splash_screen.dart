// =============================================================================
// OnboardingSplashScreen
// -----------------------------------------------------------------------------
// Purpose:
//   4-page auto-advancing carousel shown only on first launch. Introduces
//   the app's value props (jobs, hiring, verification). When the user
//   finishes or skips, an "onboarding completed" flag is persisted in
//   secure storage so the splash screen never shows it again.
//
// Navigation:
//   In:  from SplashScreen on first launch.
//   Out: -> WelcomeScreen (sets onboarding_completed=true)
//
// Key state:
//   Persists via ApiService.setOnboardingCompleted().
//
// Editing tips:
//   - Page list lives in _pages. Add/remove/reorder to change messaging.
//   - _startAutoPlay() advances every 4s; remove or adjust for manual-only.
//   - "Get Started" appears on the last page only.
// =============================================================================

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/colors.dart';
import '../state/app_state.dart';
import '../../services/api_service.dart';

class OnboardingSplashScreen extends StatefulWidget {
  const OnboardingSplashScreen({super.key});

  @override
  State<OnboardingSplashScreen> createState() => _OnboardingSplashScreenState();
}

class _OnboardingSplashScreenState extends State<OnboardingSplashScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  Timer? _timer;

  final List<Map<String, dynamic>> _pages = [
    {
      'icon': Icons.security_rounded,
      'title': 'Welcome to Ulinzi Pro',
      'subtitle': 'Connecting professional guards with global opportunities',
      'color': AppColors.primary,
    },
    {
      'icon': Icons.work_rounded,
      'title': 'Find Security Jobs',
      'subtitle': 'Browse verified security jobs and career opportunities across multiple countries',
      'color': AppColors.teal,
    },
    {
      'icon': Icons.business_rounded,
      'title': 'Hire Professional Guards',
      'subtitle': 'Employers can post jobs and find qualified guards easily',
      'color': AppColors.orange,
    },
    {
      'icon': Icons.verified_user_rounded,
      'title': 'Verified & Secure',
      'subtitle': 'All users go through email verification and document validation',
      'color': AppColors.success,
    },
  ];

  @override
  void initState() {
    super.initState();
    _startAutoPlay();
  }

  void _startAutoPlay() {
    _timer = Timer.periodic(const Duration(seconds: 4), (timer) {
      if (_currentPage < _pages.length - 1) {
        _pageController.nextPage(
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeInOut,
        );
      } else {
        _timer?.cancel();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  void _onSkip() {
    final appState = Provider.of<AppState>(context, listen: false);
    ApiService.setOnboardingCompleted();
    appState.navigateTo('welcome');
  }

  void _onNext() {
    if (_currentPage < _pages.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    } else {
      final appState = Provider.of<AppState>(context, listen: false);
      ApiService.setOnboardingCompleted();
      appState.navigateTo('welcome');
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isSmallScreen = size.width < 360;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                onPageChanged: (index) {
                  setState(() {
                    _currentPage = index;
                  });
                },
                itemCount: _pages.length,
                itemBuilder: (context, index) {
                  final page = _pages[index];
                  return Center(
                    child: Padding(
                      padding: EdgeInsets.all(isSmallScreen ? 24 : 40),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: isSmallScreen ? 80 : 120,
                            height: isSmallScreen ? 80 : 120,
                            decoration: BoxDecoration(
                              color: page['color'].withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(32),
                            ),
                            child: Icon(
                              page['icon'],
                              size: isSmallScreen ? 40 : 56,
                              color: page['color'],
                            ),
                          ),
                          SizedBox(height: isSmallScreen ? 32 : 48),
                          Text(
                            page['title'],
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: isSmallScreen ? 20 : 26,
                              fontWeight: FontWeight.w800,
                              color: AppColors.text,
                              height: 1.25,
                            ),
                          ),
                          SizedBox(height: isSmallScreen ? 12 : 16),
                          Text(
                            page['subtitle'],
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: isSmallScreen ? 13 : 15,
                              color: AppColors.muted,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(_pages.length, (index) {
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        margin: const EdgeInsets.only(right: 8),
                        width: _currentPage == index ? 24 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: _currentPage == index
                              ? AppColors.primary
                              : AppColors.border,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      if (_currentPage < _pages.length - 1)
                        TextButton(
                          onPressed: _onSkip,
                          child: const Text(
                            'Skip',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.faint,
                            ),
                          ),
                        )
                      else
                        const SizedBox(width: 1),
                      const Spacer(),
                      ElevatedButton(
                        onPressed: _onNext,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 14,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          elevation: 2,
                        ),
                        child: Row(
                          children: [
                            Text(
                              _currentPage == _pages.length - 1
                                  ? 'Get Started'
                                  : 'Next',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Icon(
                              _currentPage == _pages.length - 1
                                  ? Icons.arrow_forward_rounded
                                  : Icons.arrow_right_rounded,
                              size: 18,
                            ),
                          ],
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
}
