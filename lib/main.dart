import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'services/local_notifications.dart';
import 'ui/core/colors.dart';
import 'ui/state/app_state.dart';
import 'ui/screens/splash_screen.dart';
import 'ui/screens/welcome_screen.dart';
import 'ui/screens/login_screen.dart';
import 'ui/screens/registration_wizard_screen.dart';
import 'ui/screens/signup_screen.dart';

import 'ui/screens/payment_success_screen.dart';
import 'ui/screens/main_shell.dart';
import 'ui/screens/browse_jobs_screen.dart';
import 'ui/screens/filter_modal.dart';
import 'ui/screens/job_details_screen.dart';
import 'ui/screens/application_success_screen.dart';
import 'ui/screens/notifications_screen.dart';
import 'ui/screens/notification_settings_screen.dart';
import 'ui/screens/my_information_screen.dart';
import 'ui/screens/documents_screen.dart';
import 'ui/screens/saved_jobs_screen.dart';
import 'ui/screens/change_email_screen.dart';
import 'ui/screens/change_phone_screen.dart';
import 'ui/screens/account_settings_screen.dart';
import 'ui/screens/subscription_screen.dart';
import 'ui/screens/payment_method_screen.dart';
import 'ui/screens/onboarding_splash_screen.dart';
import 'ui/screens/role_selection_screen.dart';
import 'ui/screens/magic_screen.dart';
import 'ui/screens/employer_wizard_screen.dart';
import 'ui/screens/employer_dashboard.dart';
import 'ui/screens/employer_applications_tab.dart';
import 'ui/screens/employer_accepted_drivers_screen.dart';
import 'ui/screens/post_job_screen.dart';
import 'ui/screens/driver_profile_screen.dart';
import 'ui/screens/employer_my_information_screen.dart';
import 'ui/screens/support_chat_screen.dart';

// ============================================================
// FCM — Background message handler
// Must be a TOP-LEVEL function (not inside any class).
// ============================================================
@pragma('vm:entry-point')
Future<void> _firebaseBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  debugPrint(
    '🔔 [FCM] background: id=${message.messageId} '
    'title="${message.notification?.title}"',
  );
}

// Global reference so notification taps can drive navigation
// even when the app was launched from a terminated state.
AppState? _globalAppState;

// ============================================================
// MAIN
// ============================================================
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Initialize Firebase
  await Firebase.initializeApp();

  // 2. Register the top-level background handler
  FirebaseMessaging.onBackgroundMessage(_firebaseBackgroundHandler);

  // 3. Request OS-level permission (Android 13+ / iOS)
  final settings = await FirebaseMessaging.instance.requestPermission(
    alert: true,
    badge: true,
    sound: true,
  );
  debugPrint('🔔 [FCM] permission status: ${settings.authorizationStatus}');

  // 4. Foreground messages (app open) — show a local notification banner
  await LocalNotifications.init();

  FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
    debugPrint(
      '🔔 [FCM] foreground: title="${message.notification?.title}" '
      'data=${message.data}',
    );

    await LocalNotifications.showFromRemoteMessage(
      message.notification?.title,
      message.notification?.body,
      payload: message.data['screen'] as String?,
    );
  });

  // 5. Notification tapped while app was in the background
  FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
    debugPrint('🔔 [FCM] onMessageOpenedApp: data=${message.data}');
    _handleNotificationTap(message);
  });

  // 6. App launched from a terminated state via a notification tap
  final RemoteMessage? initialMessage =
      await FirebaseMessaging.instance.getInitialMessage();

  // 7. Token refresh — re-register with the backend
  FirebaseMessaging.instance.onTokenRefresh.listen((String token) async {
    debugPrint('🔔 [FCM] token refreshed: $token');
    // Registration with backend already happens after login;
    // this is here to catch token rotations mid-session.
  });

  // 8. Build the app
  final appState = AppState();
  _globalAppState = appState;

  runApp(
    ChangeNotifierProvider(
      create: (_) => appState,
      child: const DrmsEmployeeApp(),
    ),
  );

  // 9. If the app was launched by a notification tap, route after first frame
  if (initialMessage != null) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _handleNotificationTap(initialMessage);
    });
  }
}

// ============================================================
// FCM — Notification tap router
// ============================================================
void _handleNotificationTap(RemoteMessage message) {
  final String? screen = message.data['screen'];
  final AppState? appState = _globalAppState;
  if (appState == null) return;

  if (screen != null && screen.isNotEmpty) {
    appState.navigateTo(screen);
  } else {
    appState.navigateTo('notifications');
  }
}

// ============================================================
// APP ROOT
// ============================================================
class DrmsEmployeeApp extends StatelessWidget {
  const DrmsEmployeeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Ulinzi Pro',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: AppColors.bg,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          primary: AppColors.primary,
          secondary: AppColors.teal,
          tertiary: AppColors.orange,
        ),
      ),
      home: const AppRouter(),
    );
  }
}

class AppRouter extends StatelessWidget {
  const AppRouter({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final screen = appState.currentScreen;

    switch (screen) {
      case 'splash':
        return const SplashScreen();
      case 'onboarding':
        return const OnboardingSplashScreen();
      case 'welcome':
        return const WelcomeScreen();
      case 'login':
        return const LoginScreen();
      case 'roleSelection':
        return const RoleSelectionScreen();
      case 'signup':
        return const SignupScreen();
      // case 'employerOtp':
      //   return const EmployerOtpScreen();
      case 'magic':
        return const MagicScreen();
      case 'employerWizard':
        return const EmployerWizardScreen();
      case 'employerDashboard':
        return const EmployerDashboard();
      case 'postJob':
        return const PostJobScreen();
      case 'employerApplications':
        return const EmployerApplicationsTab();
      case 'employerAcceptedDrivers':
        return const EmployerAcceptedDriversScreen();
      case 'driverProfile':
        return const DriverProfileScreen();
      case 'wizard':
      case 'registrationWizard':
        return const RegistrationWizardScreen();
      case 'paySuccess':
        return const PaymentSuccessScreen();
      case 'mainShell':
        return const MainShell();
      case 'allJobs':
        return const BrowseJobsScreen();
      case 'filterModal':
        return const FilterModal();
      case 'jobDetail':
        return const JobDetailsScreen();
      case 'appSuccess':
        return const ApplicationSuccessScreen();
      case 'notifications':
        return const NotificationsScreen();
      case 'supportChat':
        return const SupportChatScreen();
      case 'notificationSettings':
        return const NotificationSettingsScreen();
      case 'myInformation':
        return const MyInformationScreen();
      case 'employerMyInformation':
        return const EmployerMyInformationScreen();
      case 'documents':
        return const DocumentsScreen();
      case 'savedJobs':
        return const SavedJobsScreen();
      // ✅ NEW: Change email/phone routes
      case 'changeEmail':
        return const ChangeEmailScreen();
      case 'changePhone':
        return const ChangePhoneScreen();
      case 'accountSettings':
        return const AccountSettingsScreen();
      case 'subscription':
        return const SubscriptionScreen();
      case 'paymentMethod':
        return const PaymentMethodScreen();
      default:
        return const OnboardingSplashScreen();
    }
  }
}
