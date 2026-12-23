import 'dart:async';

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
  bool _serviceUnavailable = false;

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
      _serviceUnavailable = false;
    });

    final appState = Provider.of<AppState>(context, listen: false);
    try {
      final hasOnboarded = await ApiService.hasCompletedOnboarding();
      final token = await ApiService.getAuthToken();
      if (!mounted) return;

      if (!hasOnboarded) {
        setState(() => _isLoading = false);
        appState.navigateTo('onboarding');
        return;
      }

      if (token == null || token.isEmpty) {
        setState(() => _isLoading = false);
        appState.navigateTo('welcome');
        return;
      }

      final session = await ApiService.checkSession();
      if (!mounted) return;
      if (session['success'] != true) {
        final message = (session['message'] ?? '').toString().toLowerCase();
        if (message.contains('401') ||
            message.contains('unauthorized') ||
            message.contains('expired')) {
          await ApiService.clearAuthToken();
          await ApiService.clearCachedUser();
          appState.navigateTo('login');
        } else {
          final isNetworkFailure =
              message.contains('socketexception') ||
              message.contains('failed host lookup') ||
              message.contains('clientexception') ||
              message.contains('network is unreachable') ||
              message.contains('connection timed out') ||
              message.contains('connection reset');
          await _handleOffline(
            appState,
            token: token,
            hasOnboarded: hasOnboarded,
            serviceUnavailable: !isNetworkFailure,
          );
        }
        return;
      }

      final user = Map<String, dynamic>.from(session['user']);
      await ApiService.setCachedUser(user);
      await _routeUser(appState, user);
      if (mounted) setState(() => _isLoading = false);
    } catch (e) {
      if (!mounted) return;
      await _handleOffline(appState, serviceUnavailable: true);
    }
  }

  Future<void> _handleOffline(
    AppState appState, {
    String? token,
    bool? hasOnboarded,
    bool serviceUnavailable = false,
  }) async {
    final savedToken = token ?? await ApiService.getAuthToken();
    final cachedUser = await ApiService.getCachedUser();
    final onboardingComplete =
        hasOnboarded ?? await ApiService.hasCompletedOnboarding();
    final canContinueOffline =
        onboardingComplete &&
        savedToken != null &&
        savedToken.isNotEmpty &&
        cachedUser != null;

    if (!mounted) return;
    setState(() {
      _hasNoInternet = true;
      _isLoading = false;
      _serviceUnavailable = serviceUnavailable;
    });

    final shouldRetry = await _showConnectNetworkSheet(
      canContinueOffline: canContinueOffline,
      serviceUnavailable: serviceUnavailable,
    );
    if (!mounted) return;
    if (shouldRetry == true) {
      await _initializeApp();
      return;
    }

    if (canContinueOffline && cachedUser != null) {
      await _routeUser(appState, cachedUser, isOffline: true);
    }
  }

  Future<bool?> _showConnectNetworkSheet({
    required bool canContinueOffline,
    bool serviceUnavailable = false,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Container(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: AppColors.recruitBlue,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(
                serviceUnavailable ? Icons.cloud_off_rounded : Icons.wifi_off_rounded,
                size: 30,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              serviceUnavailable
                  ? 'GRMS service unavailable'
                  : 'Connect to a network',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              serviceUnavailable
                  ? 'Your device is connected, but GRMS could not verify your session. Please try again shortly.'
                  : 'Please connect to the internet to sync your account and continue.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.5,
                height: 1.4,
                color: AppColors.muted,
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => Navigator.pop(sheetContext, true),
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Try Again'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            if (canContinueOffline)
              TextButton(
                onPressed: () => Navigator.pop(sheetContext, false),
                child: const Text('Continue Offline'),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _routeUser(
    AppState appState,
    Map<String, dynamic> user, {
    bool isOffline = false,
  }) async {
    final role = (user['role'] ?? '').toString().toUpperCase();
    appState.setUserRole(role);

    if (isOffline) {
      appState.regEmail = (user['email'] ?? '').toString();
      appState.regPhone = (user['phone'] ?? '').toString();
    } else {
      appState.setUserFromLogin(user);
    }
    if (!mounted) return;

    if (role == 'EMPLOYER') {
      if (!isOffline) {
        await appState.loadEmployerProfile();
        await _updateEmployerRegistrationStatus(appState);
        if (appState.isEmployerRegistrationComplete) {
          await appState.loadSubscriptionStatus();
        }
      }
      if (!mounted) return;
      appState.navigateTo(
        !appState.isEmployerRegistrationComplete
            ? 'employerWizard'
            : appState.hasActiveSubscription
            ? 'employerDashboard'
            : 'subscription',
      );
      return;
    }

    if (role == 'EMPLOYEE') {
      final progressStatus = isOffline
          ? await ApiService.getCachedRegistrationStatus() ?? const {}
          : await ApiService.getRegistrationStatus();
      if (!mounted) return;
      final step =
          int.tryParse(
            (progressStatus['wizard_step'] ?? appState.wizardStep).toString(),
          ) ??
          appState.wizardStep;
      await appState.setWizardStep(step);

      if (progressStatus['is_complete'] != true) {
        appState.navigateTo('registrationWizard');
        return;
      }

      if (!isOffline && !await appState.loadProfileData()) {
        appState.navigateTo('login');
        return;
      }
      if (!isOffline) await appState.loadSubscriptionStatus();
      if (!mounted) return;
      appState.navigateTo('mainShell');
      return;
    }

    if (!isOffline) await appState.loadEmployerProfile();
    if (!mounted) return;
    if (appState.empCompanyName.isNotEmpty || appState.empFullName.isNotEmpty) {
      if (!isOffline) {
        await _updateEmployerRegistrationStatus(appState);
        if (appState.isEmployerRegistrationComplete) {
          await appState.loadSubscriptionStatus();
        }
      }
      if (!mounted) return;
      appState.navigateTo(
        !appState.isEmployerRegistrationComplete
            ? 'employerWizard'
            : appState.hasActiveSubscription
            ? 'employerDashboard'
            : 'subscription',
      );
      return;
    }
    appState.navigateTo('login');
  }

  Future<void> _updateEmployerRegistrationStatus(AppState appState) async {
    final status = await ApiService.getEmployerRegistrationStatus();
    final step = int.tryParse((status['wizard_step'] ?? 1).toString()) ?? 1;
    appState.employerWizardStep = step.clamp(1, 5).toInt();
    appState.isEmployerRegistrationComplete = status['is_complete'] == true;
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
            colors: [
              AppColors.primaryDeep,
              AppColors.primary,
              Color(0xFF2C51B8),
            ],
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.security_rounded,
                    color: AppColors.orange,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 10),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Ulinzi Pro',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: -0.5,
                      ),
                    ),
                    Text(
                      'GUARD RECRUITMENT',
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        color: AppColors.orange,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 40),
              child: Text(
                'Connecting professional guards to global opportunities',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13.5, color: Color(0xFFCBD3F2)),
              ),
            ),
            const SizedBox(height: 44),
            if (_isLoading)
              const CircularProgressIndicator(color: AppColors.orange)
            else
              Container(
                width: 120,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Container(
                  width: 70,
                  decoration: BoxDecoration(
                    color: AppColors.orange,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),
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
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: AppColors.recruitBlue,
                borderRadius: BorderRadius.circular(26),
              ),
              child: Icon(
                _serviceUnavailable
                    ? Icons.cloud_off_rounded
                    : Icons.wifi_off_rounded,
                size: 46,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 22),
            Text(
              _serviceUnavailable
                  ? 'GRMS service unavailable'
                  : 'No Internet Connection',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _serviceUnavailable
                  ? 'Your device is connected, but GRMS could not verify your session. Please try again shortly.'
                  : 'Please check your connection and try again',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13.5, color: AppColors.muted),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _initializeApp,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Try Again'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 13,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
