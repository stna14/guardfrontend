// =============================================================================
// LoginScreen
// -----------------------------------------------------------------------------
// Purpose:
//   Authenticates existing users via email/phone + password and stores the
//   JWT in secure storage for later session checks. Also exposes forgot
//   password and "create account" entry points.
//
// Navigation:
//   In:  from SplashScreen (returning users), WelcomeScreen "Login" link.
//   Out: -> MainShell               (profile complete – both roles)
//        -> RegistrationWizardScreen (employee, incomplete profile)
//        -> EmployerWizardScreen     (employer, incomplete profile)
//        -> EmployerDashboard        (employer, complete)
//        -> SignupScreen / etc.     (role-dependent)
//
// Key state:
//   ApiService.login() / setAuthToken()  -- writes "auth_token" to storage.
//   AppState.userRole is set to determine navigation.
// =============================================================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/colors.dart';
import '../state/app_state.dart';
import '../../services/api_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  Future<void> _showForgotPasswordDialog() async {
    final emailController = TextEditingController(
      text: _identifierController.text.contains('@')
          ? _identifierController.text.trim()
          : '',
    );
    var isSubmitting = false;
    var resetLinkSent = false;
    String? resetMessage;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(
            resetLinkSent ? 'Check your email' : 'Reset your password',
          ),
          content: resetLinkSent
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: const BoxDecoration(
                        color: Color(0xFFE8F5E9),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.check_rounded,
                        color: Color(0xFF2E7D32),
                        size: 36,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      resetMessage ??
                          'Reset link sent to ${emailController.text.trim()}',
                      textAlign: TextAlign.center,
                    ),
                  ],
                )
              : TextField(
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'Email address',
                    hintText: 'you@example.com',
                  ),
                ),
          actions: [
            if (!resetLinkSent)
              TextButton(
                onPressed: isSubmitting
                    ? null
                    : () => Navigator.of(dialogContext).pop(),
                child: const Text('Cancel'),
              ),
            FilledButton(
              onPressed: resetLinkSent
                  ? () => Navigator.of(dialogContext).pop()
                  : isSubmitting
                  ? null
                  : () async {
                      final emailRegex = RegExp(
                        r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
                      );
                      final trimmedEmail = emailController.text.trim();

                      if (trimmedEmail.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Please enter your email address'),
                            backgroundColor: Colors.red,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                        return;
                      }

                      if (!emailRegex.hasMatch(trimmedEmail)) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Please enter a valid email address'),
                            backgroundColor: Colors.red,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                        return;
                      }

                      setDialogState(() => isSubmitting = true);
                      try {
                        final result = await ApiService.forgotPassword(
                          email: trimmedEmail,
                        );
                        if (!mounted || !dialogContext.mounted) return;

                        if (result['success'] == true) {
                          setDialogState(() {
                            resetLinkSent = true;
                            resetMessage =
                                'A password reset link has been sent to $trimmedEmail.';
                          });
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Row(
                                children: [
                                  const Icon(
                                    Icons.error_outline,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      result['message']?.toString() ??
                                          'Failed to send reset link',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              backgroundColor: Colors.red.shade600,
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        }
                      } catch (e) {
                        if (mounted && dialogContext.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Something went wrong: ${e.toString()}',
                              ),
                              backgroundColor: Colors.red.shade600,
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        }
                      } finally {
                        if (mounted && dialogContext.mounted) {
                          setDialogState(() => isSubmitting = false);
                        }
                      }
                    },
              child: isSubmitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(resetLinkSent ? 'Done' : 'Send reset link'),
            ),
          ],
        ),
      ),
    );
    emailController.dispose();
  }

  void _onSignInTap() async {
    final identifier = _identifierController.text.trim();
    final password = _passwordController.text.trim();

    if (identifier.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please fill all fields')));
      return;
    }

    final appState = Provider.of<AppState>(context, listen: false);
    appState.setApiLoading(true);
    appState.setApiError(null);

    try {
      final result = await ApiService.login(
        identifier: identifier,
        password: password,
      );

      if (mounted) {
        if (result['success'] == true) {
          final user = result['user'];
          final rawRole = user['role'] ?? '';
          final role = rawRole.toString().toUpperCase();

          // 🔍 Debug: print the actual role from the backend
          print('🔍 [Login] raw role: "$rawRole" -> normalized: "$role"');

          // Store user info in AppState
          appState.setUserRole(role);
          appState.setUserFromLogin(user);

          // 🧠 Fallback: if role is empty or unknown, try to detect from employer profile
          if (role.isEmpty || (role != 'EMPLOYER' && role != 'EMPLOYEE')) {
            await appState.loadEmployerProfile();
            if (!mounted) return;
            if (appState.empCompanyName.isNotEmpty ||
                appState.empFullName.isNotEmpty) {
              await _routeEmployer(appState);
              return;
            }
            // Otherwise go to login (or mainShell as last resort)
            appState.navigateTo('login');
            return;
          }

          // Normal role‑based navigation
          if (role == 'EMPLOYER') {
            await appState.loadEmployerProfile();
            await _routeEmployer(appState);
          } else if (role == 'EMPLOYEE') {
            final profileResult = await ApiService.getEmployeeProfile();
            if (!mounted) return;
            if (profileResult['success'] != true ||
                profileResult['data'] is! Map) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    profileResult['message'] ??
                        'Unable to load your registration profile.',
                  ),
                  backgroundColor: Colors.red,
                ),
              );
              return;
            }

            final profileData = Map<String, dynamic>.from(
              profileResult['data'] as Map,
            );
            final personalInfo = profileData['personal_info'];
            if (personalInfo is Map && personalInfo['full_name'] != null) {
              appState.setFullName(personalInfo['full_name'].toString());
            }

            final progressStatus = await ApiService.getRegistrationStatus();
            if (!mounted) return;
            final stepValue =
                profileData['wizard_step'] ??
                progressStatus['wizard_step'] ??
                1;
            final step = (int.tryParse(stepValue.toString()) ?? 1)
                .clamp(1, 5)
                .toInt();
            await appState.setWizardStep(step);
            final registrationStatus =
                (profileData['registration_status'] ?? '')
                    .toString()
                    .toLowerCase();
            final isComplete =
                registrationStatus == 'submitted' ||
                registrationStatus == 'approved';
            if (isComplete) {
              await appState.loadSubscriptionStatus();
              if (!mounted) return;
              appState.navigateTo('mainShell');
            } else {
              appState.navigateTo('registrationWizard');
            }
          } else {
            appState.navigateTo('login');
          }
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(result['message'] ?? 'Invalid credentials'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', '')),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        appState.setApiLoading(false);
      }
    }
  }

  Future<void> _routeEmployer(AppState appState) async {
    final status = await ApiService.getEmployerRegistrationStatus();
    if (!mounted) return;

    final step = int.tryParse((status['wizard_step'] ?? 1).toString()) ?? 1;
    appState.employerWizardStep = step.clamp(1, 5).toInt();
    appState.isEmployerRegistrationComplete = status['is_complete'] == true;
    appState.navigateTo(
      appState.isEmployerRegistrationComplete
          ? 'employerDashboard'
          : 'employerWizard',
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.text),
          onPressed: () => appState.navigateTo('welcome'),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.security_rounded,
                      color: AppColors.orange,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    'GRMS',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.text,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              const Text(
                'Welcome back',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Sign in to view jobs and manage your applications.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: AppColors.muted),
              ),
              const SizedBox(height: 32),
              const Text(
                'Phone number or email',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _identifierController,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  hintText: 'john@example.com or +255712345678',
                  hintStyle: const TextStyle(
                    color: AppColors.faint,
                    fontSize: 13.5,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Password',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                decoration: InputDecoration(
                  hintText: '••••••••••',
                  hintStyle: const TextStyle(
                    color: AppColors.faint,
                    fontSize: 13.5,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_off
                          : Icons.visibility,
                      color: AppColors.faint,
                    ),
                    onPressed: () {
                      setState(() {
                        _obscurePassword = !_obscurePassword;
                      });
                    },
                  ),
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _showForgotPasswordDialog,
                  child: const Text(
                    'Forgot password?',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              appState.isApiLoading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    )
                  : ElevatedButton(
                      onPressed: _onSignInTap,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        elevation: 2,
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Sign In',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(width: 8),
                          Icon(Icons.arrow_forward_rounded, size: 18),
                        ],
                      ),
                    ),
              const SizedBox(height: 20),
              Center(
                child: GestureDetector(
                  onTap: () => appState.navigateTo('roleSelection'),
                  child: const Text.rich(
                    TextSpan(
                      text: "New here? ",
                      style: TextStyle(fontSize: 12.5, color: AppColors.muted),
                      children: [
                        TextSpan(
                          text: 'Create an account',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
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
}
