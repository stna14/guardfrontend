import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/colors.dart';
import '../state/app_state.dart';
import '../../services/api_service.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _timer;
  bool _hasNoInternet = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(seconds: 2), _initializeApp);
  }

  Future<void> _initializeApp() async {
    if (!mounted) return;
    setState(() {
      _hasNoInternet = false;
      _isLoading = true;
    });

    try {
      final results = await Connectivity().checkConnectivity();
      if (!results.any((result) => result != ConnectivityResult.none)) {
        if (!mounted) return;
        setState(() {
          _hasNoInternet = true;
          _isLoading = false;
        });
        return;
      }

      final appState = Provider.of<AppState>(context, listen: false);
      final hasOnboarded = await ApiService.hasCompletedOnboarding();
      if (!mounted) return;
      if (!hasOnboarded) {
        setState(() => _isLoading = false);
        appState.navigateTo('onboarding');
        return;
      }

      final token = await ApiService.getAuthToken();
      if (!mounted) return;
      if (token == null || token.isEmpty) {
        setState(() => _isLoading = false);
        appState.navigateTo('welcome');
        return;
      }

      final session = await ApiService.checkSession();
      if (!mounted) return;
      if (session['success'] != true) {
        final message = (session['message'] ?? '').toString().toLowerCase();
        if (message.contains('401') || message.contains('unauthorized') || message.contains('expired')) {
          await ApiService.clearAuthToken();
          await ApiService.clearCachedUser();
          appState.navigateTo('login');
        } else {
          setState(() {
            _hasNoInternet = true;
            _isLoading = false;
          });
        }
        return;
      }

      final user = Map<String, dynamic>.from(session['user']);
      await ApiService.setCachedUser(user);
      await _routeUser(appState, user);
      if (mounted) setState(() => _isLoading = false);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _hasNoInternet = true;
        _isLoading = false;
      });
    }
  }

  Future<void> _routeUser(AppState appState, Map<String, dynamic> user) async {
    final role = (user['role'] ?? '').toString().toUpperCase();
    appState.setUserRole(role);
    appState.setUserFromLogin(user);

    // Populate profile fields before any dashboard is built.
    await appState.loadProfileData();

    if (role == 'EMPLOYER') {
      await appState.resumeEmployerWizard();
      if (!mounted) return;
      appState.navigateTo(appState.isEmployerRegistrationComplete
          ? 'employerDashboard'
          : 'employerWizard');
      return;
    }

    if (role == 'EMPLOYEE') {
      final status = await ApiService.getRegistrationStatus();
      if (!mounted) return;
      final step = status['wizard_step'] ?? 1;
      appState.setWizardStep(step);
      appState.navigateTo(
        step >= 6 || status['is_complete'] == true
            ? 'mainShell'
            : 'registrationWizard',
      );
      return;
    }

    await appState.loadEmployerProfile();
    if (!mounted) return;
    if (appState.empCompanyName.isNotEmpty || appState.empFullName.isNotEmpty) {
      appState.navigateTo(appState.isEmployerRegistrationComplete
          ? 'employerDashboard'
          : 'employerWizard');
      return;
    }
    appState.navigateTo('login');
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_hasNoInternet) return _noInternetView();
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.primaryDeep, AppColors.primary, Color(0xFF2C51B8)],
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.security_rounded, color: AppColors.orange, size: 22),
              ),
              const SizedBox(width: 10),
              const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('GRMS', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white, letterSpacing: -0.5)),
                Text('GUARD RECRUITMENT', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: AppColors.orange, letterSpacing: 1.2)),
              ]),
            ]),
            const SizedBox(height: 16),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 40),
              child: Text('Connecting professional guards to global opportunities', textAlign: TextAlign.center, style: TextStyle(fontSize: 13.5, color: Color(0xFFCBD3F2))),
            ),
            const SizedBox(height: 44),
            if (_isLoading)
              const CircularProgressIndicator(color: AppColors.orange)
            else
              Container(width: 120, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(6)), child: Container(width: 70, decoration: BoxDecoration(color: AppColors.orange, borderRadius: BorderRadius.circular(6)))),
          ],
        ),
      ),
    );
  }

  Widget _noInternetView() => Scaffold(
        backgroundColor: AppColors.bg,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(width: 88, height: 88, decoration: BoxDecoration(color: AppColors.recruitBlue, borderRadius: BorderRadius.circular(26)), child: const Icon(Icons.wifi_off_rounded, size: 46, color: AppColors.primary)),
              const SizedBox(height: 22),
              const Text('No Internet Connection', textAlign: TextAlign.center, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.text)),
              const SizedBox(height: 8),
              const Text('Please check your connection and try again', textAlign: TextAlign.center, style: TextStyle(fontSize: 13.5, color: AppColors.muted)),
              const SizedBox(height: 24),
              ElevatedButton.icon(onPressed: _initializeApp, icon: const Icon(Icons.refresh_rounded), label: const Text('Try Again'), style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 13), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)))),
            ]),
          ),
        ),
      );
}
