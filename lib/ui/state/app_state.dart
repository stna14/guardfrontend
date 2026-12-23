import 'dart:async';

import 'package:flutter/material.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import '../../domain/models/job.dart';
import '../../domain/models/application.dart';
import '../../domain/models/document.dart';
import '../../data/mock_data.dart';
import '../../services/api_service.dart';

class AppState extends ChangeNotifier {
  // Navigation State
  String _currentScreen = 'splash';
  String get currentScreen => _currentScreen;

  final List<String> _screenStack = [];
  List<String> get screenStack => _screenStack;

  int _selectedBottomTab = 0;
  int get selectedBottomTab => _selectedBottomTab;

  // ============================================================
  // EMPLOYER DASHBOARD STATE
  // ============================================================
  int _selectedEmployerBottomTab = 0;
  int get selectedEmployerBottomTab => _selectedEmployerBottomTab;
  void setEmployerBottomTab(int index) {
    _selectedEmployerBottomTab = index;
    notifyListeners();
  }

  // ============================================================
  // NOTIFICATION PREFERENCES
  // ============================================================
  bool _notificationsEnabled = true;
  bool get notificationsEnabled => _notificationsEnabled;

  bool _notifyNewJobs = true;
  bool get notifyNewJobs => _notifyNewJobs;

  bool _notifyApplicationUpdates = true;
  bool get notifyApplicationUpdates => _notifyApplicationUpdates;

  Future<void> setNotificationsEnabled(bool value) async {
    _notificationsEnabled = value;
    notifyListeners();
    await ApiService.updateNotificationPreferences(notificationsEnabled: value);
  }

  Future<void> setNotifyNewJobs(bool value) async {
    _notifyNewJobs = value;
    notifyListeners();
    await ApiService.updateNotificationPreferences(notifyNewJobs: value);
  }

  Future<void> setNotifyApplicationUpdates(bool value) async {
    _notifyApplicationUpdates = value;
    notifyListeners();
    await ApiService.updateNotificationPreferences(
      notifyApplicationUpdates: value,
    );
  }

  Future<void> loadNotificationPreferences() async {
    final result = await ApiService.getNotificationPreferences();
    if (result['success']) {
      final data = result['data'];
      _notificationsEnabled = data['notifications_enabled'] ?? true;
      _notifyNewJobs = data['notify_new_jobs'] ?? true;
      _notifyApplicationUpdates = data['notify_application_updates'] ?? true;
      notifyListeners();
    }
  }

  // ============================================================
  // NOTIFICATIONS (real records from backend)
  // ============================================================
  List<Map<String, dynamic>> _notifications = [];
  List<Map<String, dynamic>> get notifications => _notifications;

  int _unreadNotificationsCount = 0;
  int get unreadNotificationsCount => _unreadNotificationsCount;

  bool _notificationsLoading = false;
  bool get notificationsLoading => _notificationsLoading;

  String? _notificationsError;
  String? get notificationsError => _notificationsError;

  Timer? _unreadPollTimer;

  /// Load the full notification list for the current user.
  Future<void> loadNotifications({bool onlyUnread = false}) async {
    _notificationsLoading = true;
    _notificationsError = null;
    notifyListeners();

    final result = await ApiService.getNotifications(
      onlyUnread: onlyUnread,
      limit: 100,
    );

    if (result['success'] == true) {
      _notifications = List<Map<String, dynamic>>.from(result['items'] ?? []);
      _unreadNotificationsCount = result['unread_count'] ?? 0;
      _notificationsError = null;
    } else {
      _notificationsError =
          result['message']?.toString() ?? 'Failed to load notifications';
    }

    _notificationsLoading = false;
    notifyListeners();
  }

  /// Load just the unread count (for the bell badge).
  Future<void> loadUnreadCount() async {
    final result = await ApiService.getUnreadNotificationCount();
    if (result['success'] == true) {
      _unreadNotificationsCount = result['unread_count'] ?? 0;
      notifyListeners();
    }
  }

  /// Poll unread count every 30 seconds — call this after login.
  void startUnreadPolling() {
    _unreadPollTimer?.cancel();
    _unreadPollTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => loadUnreadCount(),
    );
  }

  void stopUnreadPolling() {
    _unreadPollTimer?.cancel();
    _unreadPollTimer = null;
  }

  /// Mark one notification as read on the backend and update locally.
  Future<void> markNotificationRead(String id) async {
    // Optimistic update
    final index = _notifications.indexWhere((n) => n['id'] == id);
    if (index != -1 && _notifications[index]['is_read'] != true) {
      _notifications[index] = {
        ..._notifications[index],
        'is_read': true,
        'read_at': DateTime.now().toIso8601String(),
      };
      if (_unreadNotificationsCount > 0) _unreadNotificationsCount--;
      notifyListeners();
    }

    final result = await ApiService.markNotificationRead(id);
    if (result['success'] == true) {
      _unreadNotificationsCount =
          result['unread_count'] ?? _unreadNotificationsCount;
      notifyListeners();
    }
  }

  /// Mark all notifications as read.
  Future<void> markAllNotificationsRead() async {
    for (int i = 0; i < _notifications.length; i++) {
      _notifications[i] = {
        ..._notifications[i],
        'is_read': true,
        'read_at': DateTime.now().toIso8601String(),
      };
    }
    _unreadNotificationsCount = 0;
    notifyListeners();

    await ApiService.markAllNotificationsRead();
  }

  /// Delete one notification.
  Future<void> deleteNotification(String id) async {
    final removed = _notifications.firstWhere(
      (n) => n['id'] == id,
      orElse: () => <String, dynamic>{},
    );
    if (removed.isNotEmpty && removed['is_read'] != true) {
      if (_unreadNotificationsCount > 0) _unreadNotificationsCount--;
    }
    _notifications = _notifications.where((n) => n['id'] != id).toList();
    notifyListeners();

    final result = await ApiService.deleteNotification(id);
    if (result['success'] == true) {
      _unreadNotificationsCount =
          result['unread_count'] ?? _unreadNotificationsCount;
      notifyListeners();
    }
  }

  // ============================================================
  // END NOTIFICATIONS
  // ============================================================

  void resetEmployerBottomTab() {
    _selectedEmployerBottomTab = 0;
    notifyListeners();
  }

  List<Map<String, dynamic>> _employerJobs = [];
  List<Map<String, dynamic>> get employerJobs => _employerJobs;

  String? _selectedJobIdForApplications;
  String? get selectedJobIdForApplications => _selectedJobIdForApplications;
  void setSelectedJobIdForApplications(String? jobId) {
    _selectedJobIdForApplications = jobId;
    notifyListeners();
  }

  String? _selectedApplicationId;
  String? get selectedApplicationId => _selectedApplicationId;
  void setSelectedApplicationId(String? id) {
    _selectedApplicationId = id;
    notifyListeners();
  }

  List<Map<String, dynamic>> _hiredDrivers = [];
  List<Map<String, dynamic>> get hiredDrivers => _hiredDrivers;

  List<Map<String, dynamic>> _availableDrivers = [];
  List<Map<String, dynamic>> get availableDrivers => _availableDrivers;

  List<Map<String, dynamic>> _recommendedDrivers = [];
  List<Map<String, dynamic>> get recommendedDrivers => _recommendedDrivers;

  Map<String, dynamic>? _selectedDriver;
  Map<String, dynamic>? get selectedDriver => _selectedDriver;
  bool _selectedDriverFromApplication = false;
  bool get selectedDriverFromApplication => _selectedDriverFromApplication;

  void setSelectedDriver(
    Map<String, dynamic> driver, {
    bool fromApplication = false,
  }) {
    _selectedDriver = driver;
    _selectedDriverFromApplication = fromApplication;
    notifyListeners();
  }

  // Post Job form fields
  String _postJobTitle = '';
  String get postJobTitle => _postJobTitle;
  set postJobTitle(String v) => _postJobTitle = v;

  String _postJobLicenseClass = '';
  String get postJobLicenseClass => _postJobLicenseClass;
  set postJobLicenseClass(String v) => _postJobLicenseClass = v;

  String _postJobLocation = '';
  String get postJobLocation => _postJobLocation;
  set postJobLocation(String v) => _postJobLocation = v;

  String _postJobRouteType = '';
  String get postJobRouteType => _postJobRouteType;
  set postJobRouteType(String v) => _postJobRouteType = v;

  String _postJobPositions = '';
  String get postJobPositions => _postJobPositions;
  set postJobPositions(String v) => _postJobPositions = v;

  String _postJobDeadline = '';
  String get postJobDeadline => _postJobDeadline;
  set postJobDeadline(String v) => _postJobDeadline = v;

  String _postJobRequirements = '';
  String get postJobRequirements => _postJobRequirements;
  set postJobRequirements(String v) => _postJobRequirements = v;

  String _postJobDescription = '';
  String get postJobDescription => _postJobDescription;
  set postJobDescription(String v) => _postJobDescription = v;

  void addEmployerJob(Map<String, dynamic> job) {
    _employerJobs.insert(0, job);
    notifyListeners();
  }

  /// Fetch employer jobs from backend
  Future<void> loadEmployerJobs({String? status, String? search}) async {
    try {
      final result = await ApiService.getEmployerJobs(
        status: status,
        search: search,
        page: 1,
        limit: 100,
      );
      if (result['success']) {
        _employerJobs = List<Map<String, dynamic>>.from(result['items']);
        notifyListeners();
      } else {
        _apiError = result['message'];
        notifyListeners();
      }
    } catch (e) {
      _apiError = e.toString();
      notifyListeners();
    }
  }

  // ============================================================
  // EMPLOYER APPLICATIONS
  // ============================================================
  List<Map<String, dynamic>> _employerApplications = [];
  List<Map<String, dynamic>> get employerApplications => _employerApplications;

  /// Fetch employer applications from backend
  Future<void> loadEmployerApplications({String? jobId, String? status}) async {
    try {
      final result = await ApiService.getEmployerApplications(
        jobId: jobId,
        status: status,
      );
      if (result['success']) {
        _employerApplications = List<Map<String, dynamic>>.from(
          result['applications'],
        );
        notifyListeners();
      } else {
        _apiError = result['message'];
        notifyListeners();
      }
    } catch (e) {
      _apiError = e.toString();
      notifyListeners();
    }
  }

  void clearPostJobForm() {
    _postJobTitle = '';
    _postJobLicenseClass = '';
    _postJobLocation = '';
    _postJobRouteType = '';
    _postJobPositions = '';
    _postJobDeadline = '';
    _postJobRequirements = '';
    _postJobDescription = '';
    notifyListeners();
  }

  Job? _selectedJob;
  Job? get selectedJob => _selectedJob;

  ApplicationItem? _latestSubmittedApp;
  ApplicationItem? get latestSubmittedApp => _latestSubmittedApp;

  ApplicationItem? _latestApplication;
  ApplicationItem? get latestApplication => _latestApplication;

  final String _verificationStatus = 'pending';
  String get verificationStatus => _verificationStatus;

  // Role & Registration State
  String? _userRole;
  String? get userRole => _userRole;
  void setUserRole(String role) {
    _userRole = role;
    notifyListeners();
  }

  // Subscription state (simulated locally until payment integration exists).
  bool _hasActiveSubscription = false;
  bool get hasActiveSubscription =>
      _hasActiveSubscription &&
      (_subscriptionEndDate == null ||
          _subscriptionEndDate!.isAfter(DateTime.now()));
  set hasActiveSubscription(bool value) {
    _hasActiveSubscription = value;
    notifyListeners();
  }

  String _subscriptionTier = 'none';
  String get subscriptionTier => _subscriptionTier;
  set subscriptionTier(String value) {
    _subscriptionTier = value;
    notifyListeners();
  }

  DateTime? _subscriptionEndDate;
  DateTime? get subscriptionEndDate => _subscriptionEndDate;

  DateTime? _subscriptionCancelledAt;
  DateTime? get subscriptionCancelledAt => _subscriptionCancelledAt;
  bool get isSubscriptionCancelled => _subscriptionCancelledAt != null;

  Future<void> loadSubscriptionStatus() async {
    final result = await ApiService.getSubscriptionStatus();
    if (result['success'] != true) return;

    final raw = result['data'];
    final data = raw is Map && raw['data'] is Map
        ? Map<String, dynamic>.from(raw['data'] as Map)
        : Map<String, dynamic>.from(
            raw is Map ? raw : const <String, dynamic>{},
          );
    final endValue = data['end_date'] ?? data['subscription_end_date'];
    DateTime? endDate;
    if (endValue is DateTime) {
      endDate = endValue;
    } else if (endValue != null) {
      endDate = DateTime.tryParse(endValue.toString());
    }

    final activeValue =
        data['active'] ??
        data['is_active'] ??
        data['has_active_subscription'] ??
        (data['status']?.toString().toLowerCase() == 'active');
    final active =
        activeValue == true || activeValue.toString().toLowerCase() == 'true';
    final hasTimeRemaining = endDate != null && endDate.isAfter(DateTime.now());

    _subscriptionEndDate = endDate;
    final cancelledAt = data['cancelled_at'];
    _subscriptionCancelledAt = cancelledAt is DateTime
        ? cancelledAt
        : (cancelledAt == null || cancelledAt.toString().isEmpty
              ? null
              : DateTime.tryParse(cancelledAt.toString()));
    _subscriptionTier =
        (data['tier'] ??
                data['subscription_tier'] ??
                data['plan'] ??
                _subscriptionTier)
            .toString();
    _hasActiveSubscription =
        (active || hasTimeRemaining) && (endDate == null || hasTimeRemaining);
    notifyListeners();
  }

  Future<void> refreshSubscriptionStatus() => loadSubscriptionStatus();

  /// Loads the authenticated user's profile before the dashboard is shown.
  Future<bool> loadProfileData() async {
    try {
      if (_userRole?.toLowerCase() == 'employer') {
        await loadEmployerProfile();
        notifyListeners();
        return true;
      }
      final result = await ApiService.getEmployeeProfile();
      if (result['success'] != true) return false;
      final data = result['data'] as Map? ?? const {};
      final personal = data['personal_info'] as Map? ?? const {};
      regFullName = personal['full_name'] ?? regFullName;
      regGender = personal['gender'] ?? regGender;
      regDob = personal['date_of_birth'] ?? regDob;
      regPhone = personal['phone'] ?? regPhone;
      regEmail = personal['email'] ?? regEmail;
      regCountryId = personal['country_id'] ?? regCountryId;
      regCountryName = personal['country_name'] ?? regCountryName;
      regRegion = personal['region_name'] ?? regRegion;
      regAddress = personal['physical_address'] ?? regAddress;
      regPhotoPath = personal['profile_photo_document_id'] ?? regPhotoPath;
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> cancelCurrentSubscription() async {
    final result = await ApiService.cancelSubscription();
    if (result['success'] != true) return false;
    await refreshSubscriptionStatus();
    return true;
  }

  Future<bool> cancelSubscription() => cancelCurrentSubscription();

  Future<bool> upgradeSubscription({
    required String tier,
    required double amount,
  }) async {
    final result = await ApiService.upgradeSubscription(
      tier: tier,
      amount: amount,
    );
    if (result['success'] != true) return false;
    await loadSubscriptionStatus();
    return true;
  }

  String _selectedSubscriptionPlan = '';
  String get selectedSubscriptionPlan => _selectedSubscriptionPlan;
  set selectedSubscriptionPlan(String value) {
    _selectedSubscriptionPlan = value;
    notifyListeners();
  }

  String _selectedSubscriptionPrice = '';
  String get selectedSubscriptionPrice => _selectedSubscriptionPrice;
  set selectedSubscriptionPrice(String value) {
    _selectedSubscriptionPrice = value;
    notifyListeners();
  }

  int _onboardingStep = 0;
  int get onboardingStep => _onboardingStep;
  void setOnboardingStep(int step) {
    _onboardingStep = step;
    notifyListeners();
  }

  String? _employerType;
  String? get employerType => _employerType;
  void setEmployerType(String type) {
    _employerType = type;
    notifyListeners();
  }

  // ============================================================
  // EMPLOYER REGISTRATION STATE (Backend‑only fields)
  // ============================================================

  int _employerWizardStep = 1;
  int get employerWizardStep => _employerWizardStep;
  set employerWizardStep(int value) {
    _employerWizardStep = value;
    notifyListeners();
  }

  void setEmployerWizardStep(int step) => employerWizardStep = step;

  bool _isEmployerRegistrationComplete = false;
  bool get isEmployerRegistrationComplete => _isEmployerRegistrationComplete;
  set isEmployerRegistrationComplete(bool value) {
    _isEmployerRegistrationComplete = value;
    notifyListeners();
  }

  void setEmployerRegistrationComplete(bool complete) =>
      isEmployerRegistrationComplete = complete;

  // Step 1: Type (COMPANY / INDIVIDUAL)
  String _empRegistrationType = 'INDIVIDUAL';
  String get empRegistrationType => _empRegistrationType;
  set empRegistrationType(String value) {
    _empRegistrationType = value.toUpperCase();
    notifyListeners();
  }

  // Company‑specific
  String _empCompanyName = '';
  String get empCompanyName => _empCompanyName;
  set empCompanyName(String value) {
    _empCompanyName = value;
    notifyListeners();
  }

  String _empContactPersonName = '';
  String get empContactPersonName => _empContactPersonName;
  set empContactPersonName(String value) {
    _empContactPersonName = value;
    notifyListeners();
  }

  String _empContactPersonPosition = '';
  String get empContactPersonPosition => _empContactPersonPosition;
  set empContactPersonPosition(String value) {
    _empContactPersonPosition = value;
    notifyListeners();
  }

  // Individual‑specific
  String _empFullName = '';
  String get empFullName => _empFullName;
  set empFullName(String value) {
    _empFullName = value;
    notifyListeners();
  }

  // NIDA Number (individual only, optional)
  String _empNidaNumber = '';
  String get empNidaNumber => _empNidaNumber;
  set empNidaNumber(String value) {
    _empNidaNumber = value;
    notifyListeners();
  }

  // Shared fields (pre‑filled from auth, editable)
  String _empPhone = '';
  String get empPhone => _empPhone;
  set empPhone(String value) {
    _empPhone = value;
    notifyListeners();
  }

  String _empEmail = '';
  String get empEmail => _empEmail;
  set empEmail(String value) {
    _empEmail = value;
    notifyListeners();
  }

  String _empAddress = '';
  String get empAddress => _empAddress;
  set empAddress(String value) {
    _empAddress = value;
    notifyListeners();
  }

  String _empWebsite = '';
  String get empWebsite => _empWebsite;
  set empWebsite(String value) {
    _empWebsite = value;
    notifyListeners();
  }

  // Location
  String _empCountryId = '';
  String get empCountryId => _empCountryId;
  set empCountryId(String value) {
    _empCountryId = value;
    notifyListeners();
  }

  String _empCountryName = '';
  String get empCountryName => _empCountryName;
  set empCountryName(String value) {
    _empCountryName = value;
    notifyListeners();
  }

  String _empRegionName = '';
  String get empRegionName => _empRegionName;
  set empRegionName(String value) {
    _empRegionName = value;
    notifyListeners();
  }

  // Document
  String _empBusinessLicenseDocId = '';
  String get empBusinessLicenseDocId => _empBusinessLicenseDocId;
  set empBusinessLicenseDocId(String value) {
    _empBusinessLicenseDocId = value;
    notifyListeners();
  }

  // Terms
  bool _empTermsAccepted = false;
  bool get empTermsAccepted => _empTermsAccepted;
  set empTermsAccepted(bool value) {
    _empTermsAccepted = value;
    notifyListeners();
  }

  bool _empPrivacyAccepted = false;
  bool get empPrivacyAccepted => _empPrivacyAccepted;
  set empPrivacyAccepted(bool value) {
    _empPrivacyAccepted = value;
    notifyListeners();
  }

  // ============================================================
  // EMPLOYER REGISTRATION METHODS
  // ============================================================

  /// Load employer profile from backend
  Future<void> loadEmployerProfile() async {
    try {
      final result = await ApiService.getEmployerProfile();
      if (result['success']) {
        final data = result['data'];

        final regType =
            (data['employer_type'] ?? data['registration_type'] ?? 'individual')
                .toString()
                .toUpperCase();
        _empRegistrationType = regType;

        // Preserve login values if backend has no data yet
        _empPhone = data['phone'] != null && data['phone']!.isNotEmpty
            ? data['phone']
            : _empPhone;
        _empEmail = data['email'] != null && data['email']!.isNotEmpty
            ? data['email']
            : _empEmail;
        _empAddress = data['address'] ?? '';
        _empWebsite = data['website'] ?? '';
        _empCountryId = data['country_id'] ?? '';
        _empCountryName = data['country_name'] ?? '';
        _empRegionName = data['region_name'] ?? '';
        _empBusinessLicenseDocId = data['business_license_document_id'] ?? '';
        _empNidaNumber = data['nida_number'] ?? '';

        // Use submitted_at to decide if registration is complete
        _isEmployerRegistrationComplete = data['submitted_at'] != null;

        if (regType == 'COMPANY') {
          _empCompanyName = data['company_name'] ?? '';
          _empContactPersonName = data['contact_person_name'] ?? '';
          _empContactPersonPosition = data['contact_person_position'] ?? '';
          _empFullName = '';
        } else {
          _empFullName = data['full_name'] ?? '';
          _empCompanyName = '';
          _empContactPersonName = '';
          _empContactPersonPosition = '';
        }

        notifyListeners();
      }
    } catch (e) {
      print('Error loading employer profile: $e');
    }
  }

  /// Resume employer wizard – called after login or app reopen
  Future<void> resumeEmployerWizard() async {
    try {
      final status = await ApiService.getEmployerRegistrationStatus();
      _employerWizardStep = status['wizard_step'] ?? 1;

      await loadEmployerProfile();
      _isEmployerRegistrationComplete =
          status['is_complete'] ??
          (_empCompanyName.isNotEmpty || _empFullName.isNotEmpty);

      notifyListeners();
    } catch (e) {
      print('Error resuming employer wizard: $e');
    }
  }

  /// Reset employer state (logout or fresh start)
  void resetEmployerState() {
    _empRegistrationType = 'INDIVIDUAL';
    _empCompanyName = '';
    _empContactPersonName = '';
    _empContactPersonPosition = '';
    _empFullName = '';
    _empNidaNumber = '';
    _empPhone = '';
    _empEmail = '';
    _empAddress = '';
    _empWebsite = '';
    _empCountryId = '';
    _empCountryName = '';
    _empRegionName = '';
    _empBusinessLicenseDocId = '';
    _empTermsAccepted = false;
    _empPrivacyAccepted = false;
    _employerWizardStep = 1;
    _isEmployerRegistrationComplete = false;
    notifyListeners();
  }

  // ============================================================
  // OLD EMPLOYER DATA (kept for backward compatibility)
  // ============================================================

  Map<String, dynamic> _employerData = {};
  Map<String, dynamic> get employerData => _employerData;
  void setEmployerData(Map<String, dynamic> data) {
    _employerData = data;
    notifyListeners();
  }

  void resetRegistration() {
    _userRole = null;
    _onboardingStep = 0;
    _employerType = null;
    _employerWizardStep = 1;
    _employerData = {};
    _registeredEmail = null;
    _wizardStep = 1;
    _screenStack.clear();
    _hasActiveSubscription = false;
    _subscriptionTier = 'none';
    _selectedSubscriptionPlan = '';
    _selectedSubscriptionPrice = '';
    _subscriptionEndDate = null;
    _subscriptionCancelledAt = null;
    resetEmployerState();
    notifyListeners();
  }

  // API State
  bool _isApiLoading = false;
  bool get isApiLoading => _isApiLoading;

  String? _apiError;
  String? get apiError => _apiError;

  String? _registeredEmail;
  String? get registeredEmail => _registeredEmail;

  void setApiLoading(bool loading) {
    _isApiLoading = loading;
    notifyListeners();
  }

  void setApiError(String? error) {
    _apiError = error;
    notifyListeners();
  }

  void setRegisteredEmail(String email) {
    _registeredEmail = email;
    notifyListeners();
  }

  void setLatestApplication(ApplicationItem app) {
    _latestApplication = app;
    notifyListeners();
  }

  void setJobs(List<Job> jobs) {
    _jobs = jobs;
    notifyListeners();
  }

  void markSavedJobs(List<String> savedIds) {
    for (var job in _jobs) {
      job.isSaved = savedIds.contains(job.id);
    }
    notifyListeners();
  }

  void setFullName(String name) {
    regFullName = name;
    notifyListeners();
  }

  // Search & Filter State
  String _searchQuery = '';
  String get searchQuery => _searchQuery;

  String _selectedCategory = 'Any';
  String get selectedCategory => _selectedCategory;

  String _selectedCountry = 'Any';
  String get selectedCountry => _selectedCountry;

  String _selectedExperience = 'Any';
  String get selectedExperience => _selectedExperience;

  String _selectedEducation = 'Any';
  String get selectedEducation => _selectedEducation;

  String _selectedSort = 'Newest first';
  String get selectedSort => _selectedSort;

  // Data Store
  late List<Job> _jobs;
  List<Job> get jobs => _jobs;

  late List<ApplicationItem> _applications;
  List<ApplicationItem> get applications => _applications;

  late List<UserDocument> _documents;
  List<UserDocument> get documents => _documents;

  // ============================================================
  // EMPLOYEE REGISTRATION WIZARD STATE (unchanged)
  // ============================================================

  int _wizardStep = 1;
  int get wizardStep => _wizardStep;

  // Step 1: Personal Details
  String regFullName = '';
  String regGender = '';
  String regDob = '';
  String regPhone = '';
  String regEmail = '';
  String regCountryId = '';
  String regCountryName = '';
  String regRegion = '';
  String regAddress = '';
  String regPhotoPath = '';

  // Step 2: Identification
  String regIdType = 'NIDA';
  String regIdNumber = '';
  String regIdFrontImage = '';
  String regNidaNumber = '';
  String regNidaFront = '';
  String regNidaBack = '';
  String regPassportNumber = '';
  String regPassportExpiry = '';

  // Step 3-4: Professional & Driving
  String regOccupation = '';
  String regPreferredCategory = '';
  String regYearsExperience = '';
  int regYearsOfExperience = 0;
  String regEducationLevel = '';
  bool regHasPermit = false;
  String regPermitNumber = '';
  String regPermitExpiryDate = '';
  String regPermitImage = '';
  List<String> regSelectedFirearmIds = [];
  List<String> regSelectedSkillIds = [];
  String regVehicleTypes = '';

  // Step 5: Documents
  String regCvFile = '';
  List<String> regAcademicCerts = [];
  List<String> regTradeCerts = [];

  // Step 6: Review Consent
  bool regTermsAccepted = false;

  // Step 7: Payment
  String paymentMethod = 'M-Pesa';
  String paymentPhone = '';
  String paymentTransactionRef = '';
  String paymentDate = '';
  bool isPaid = false;

  AppState() {
    _jobs = MockData.getJobs();
    _applications = MockData.getApplications();
    _documents = MockData.getDocuments();
    _notifications = [];
  }

  @override
  void dispose() {
    _unreadPollTimer?.cancel();
    super.dispose();
  }

  // ============================================================
  // SET USER FROM LOGIN (AUTO-FILL EMAIL & PHONE)
  // ============================================================

  void setUserFromLogin(Map<String, dynamic> user) {
    regEmail = user['email'] ?? '';
    regPhone = user['phone'] ?? '';
    // Also pre-fill employer fields
    _empEmail = user['email'] ?? '';
    _empPhone = user['phone'] ?? '';

    // Start polling unread notifications in the background
    startUnreadPolling();
    loadUnreadCount();

    // 🔔 Register this device for push notifications (fire-and-forget)
    _registerFcmToken();
    refreshSubscriptionStatus();

    notifyListeners();
  }

  /// Get the device's FCM token and register it with the backend.
  /// Called after login. Silent on failure — polling still works as fallback.
  Future<void> _registerFcmToken() async {
    try {
      // Request permission is already handled in main.dart.
      // Here we just fetch the token and post it.
      final fcmToken = await FirebaseMessaging.instance.getToken();
      if (fcmToken == null || fcmToken.isEmpty) {
        return;
      }
      await ApiService.registerDeviceToken(fcmToken);
    } catch (e) {
      print('🔔 [FCM] _registerFcmToken failed: $e');
    }
  }

  void navigateTo(String screen, {Job? job}) {
    if (_currentScreen != 'splash' && _currentScreen != 'onboarding') {
      if (screen == 'login' ||
          screen == 'welcome' ||
          screen == 'roleSelection' ||
          screen == 'onboarding' ||
          screen == 'mainShell' ||
          screen == 'employerDashboard' ||
          screen == 'splash') {
        _screenStack.clear();
      } else {
        _screenStack.add(_currentScreen);
      }
    }
    _currentScreen = screen;
    if (screen == 'employerDashboard') _selectedEmployerBottomTab = 0;
    if (job != null) {
      _selectedJob = job;
    }
    notifyListeners();
  }

  void goBack() {
    if (_screenStack.isNotEmpty) {
      final previous = _screenStack.removeLast();
      _currentScreen = previous;
      notifyListeners();
    } else {
      _currentScreen = 'employerDashboard';
      notifyListeners();
    }
  }

  void setBottomTab(int index) {
    _selectedBottomTab = index;
    _currentScreen = 'mainShell';
    notifyListeners();
  }

  Future<void> setWizardStep(int step) async {
    _wizardStep = step.clamp(1, 6).toInt();
    notifyListeners();
    await _persistWizardStep(_wizardStep);
  }

  Future<void> _persistWizardStep(int step) async {
    try {
      await ApiService.cacheRegistrationWizardStep(step);
    } catch (e, stackTrace) {
      debugPrint('Unable to cache registration wizard step: $e');
      debugPrint('$stackTrace');
    }
  }

  Future<void> nextWizardStep() async {
    if (_wizardStep < 6) {
      await setWizardStep(_wizardStep + 1);
    }
  }

  Future<void> prevWizardStep() async {
    if (_wizardStep > 1) {
      await setWizardStep(_wizardStep - 1);
    }
  }

  // ============================================================
  // BUILD APPLICATION PAYLOAD
  // ============================================================

  Map<String, dynamic> buildApplicationPayload() {
    return {
      'personal': {
        'full_name': regFullName,
        'gender': regGender,
        'date_of_birth': regDob,
        'phone': regPhone,
        'email': regEmail,
        'country_id': regCountryId,
        'country_name': regCountryName,
        'region_name': regRegion,
        'physical_address': regAddress,
        'photo_path': regPhotoPath,
      },
      'identification': {
        'id_type': regIdType,
        'id_number': regIdNumber,
        'id_front_image': regIdFrontImage,
        'nida_number': regNidaNumber,
        'nida_front': regNidaFront,
        'nida_back': regNidaBack,
        'passport_number': regPassportNumber,
        'passport_expiry': regPassportExpiry,
      },
      'professional': {
        'occupation': regOccupation,
        'preferred_category': regPreferredCategory,
        'years_experience': regYearsExperience,
        'years_of_experience': regYearsOfExperience,
        'education_level': regEducationLevel,
        'vehicle_types': regVehicleTypes,
      },
      'permit': {
        'has_permit': regHasPermit,
        'permit_number': regHasPermit ? regPermitNumber : null,
        'permit_expiry_date': regHasPermit ? regPermitExpiryDate : null,
        'permit_image': regHasPermit ? regPermitImage : null,
        'firearm_ids': regHasPermit ? regSelectedFirearmIds : <String>[],
      },
      'skills': {'skill_ids': regSelectedSkillIds},
      'documents': {
        'cv_file': regCvFile,
        'academic_certs': regAcademicCerts,
        'trade_certs': regTradeCerts,
      },
      'payment': {
        'method': paymentMethod,
        'phone': paymentPhone,
        'transaction_ref': paymentTransactionRef,
        'date': paymentDate,
        'is_paid': isPaid,
      },
    };
  }

  void toggleSaveJob(Job job) async {
    final result = await ApiService.toggleSavedJob(job.id);
    if (result['success']) {
      job.isSaved = result['saved'];
      notifyListeners();
    } else {
      _apiError = result['message'] ?? 'Failed to save job';
      notifyListeners();
    }
  }

  void applyForJob(Job job) {
    final newRef =
        'APP-2026-${(10000 + _applications.length * 47 + 19).toString()}';
    final newApp = ApplicationItem(
      id: 'app_${DateTime.now().millisecondsSinceEpoch}',
      referenceNumber: newRef,
      jobId: job.id,
      jobTitle: job.title,
      location: job.location,
      appliedDate: 'Today',
      status: ApplicationStatus.submitted,
    );
    _applications.insert(0, newApp);
    _latestSubmittedApp = newApp;
    _selectedJob = job;
    navigateTo('appSuccess');
  }

  void updateSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setSelectedCategory(String category) {
    _selectedCategory = category;
    notifyListeners();
  }

  void setSelectedCountry(String country) {
    _selectedCountry = country;
    notifyListeners();
  }

  void setSelectedExperience(String exp) {
    _selectedExperience = exp;
    notifyListeners();
  }

  void setSelectedEducation(String edu) {
    _selectedEducation = edu;
    notifyListeners();
  }

  void setSelectedSort(String sort) {
    _selectedSort = sort;
    notifyListeners();
  }

  void resetFilters() {
    _selectedCategory = 'Any';
    _selectedCountry = 'Any';
    _selectedExperience = 'Any';
    _selectedEducation = 'Any';
    _selectedSort = 'Newest first';
    _searchQuery = '';
    notifyListeners();
  }

  // ============================================================
  // FILTERED JOBS
  // ============================================================

  List<Job> get filteredJobs {
    List<Job> result = _jobs.where((job) {
      if (_selectedCategory != 'Any') {
        if (!job.category.toLowerCase().contains(
          _selectedCategory.toLowerCase(),
        )) {
          return false;
        }
      }
      if (_selectedCountry != 'Any') {
        if (!job.country.toLowerCase().contains(
          _selectedCountry.toLowerCase(),
        )) {
          return false;
        }
      }
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final matchTitle = job.title.toLowerCase().contains(q);
        final matchCompany = job.company.toLowerCase().contains(q);
        final matchLoc = job.location.toLowerCase().contains(q);
        final matchCat = job.category.toLowerCase().contains(q);
        if (!matchTitle && !matchCompany && !matchLoc && !matchCat) {
          return false;
        }
      }
      return true;
    }).toList();

    if (_selectedSort == 'Deadline approaching') {
      result.sort((a, b) {
        final dateA = _parseDeadline(a.deadline);
        final dateB = _parseDeadline(b.deadline);
        return dateA.compareTo(dateB);
      });
    } else if (_selectedSort == 'Oldest first') {
      result = result.reversed.toList();
    }

    return result;
  }

  DateTime _parseDeadline(String deadline) {
    final parts = deadline.split(' ');
    if (parts.length != 2) return DateTime.now().add(const Duration(days: 365));

    final day = int.tryParse(parts[0]) ?? 1;
    final monthStr = parts[1].toLowerCase();
    int month = 1;
    switch (monthStr) {
      case 'jan':
        month = 1;
        break;
      case 'feb':
        month = 2;
        break;
      case 'mar':
        month = 3;
        break;
      case 'apr':
        month = 4;
        break;
      case 'may':
        month = 5;
        break;
      case 'jun':
        month = 6;
        break;
      case 'jul':
        month = 7;
        break;
      case 'aug':
        month = 8;
        break;
      case 'sep':
        month = 9;
        break;
      case 'oct':
        month = 10;
        break;
      case 'nov':
        month = 11;
        break;
      case 'dec':
        month = 12;
        break;
    }
    final now = DateTime.now();
    DateTime parsed = DateTime(now.year, month, day);
    if (parsed.isBefore(now)) {
      parsed = DateTime(now.year + 1, month, day);
    }
    return parsed;
  }

  List<Job> get savedJobs => _jobs.where((j) => j.isSaved).toList();

  void updateDocument(String id, String newFileName, DocumentStatus newStatus) {
    final docIndex = _documents.indexWhere((d) => d.id == id);
    if (docIndex != -1) {
      _documents[docIndex].fileName = newFileName;
      _documents[docIndex].status = newStatus;
      notifyListeners();
    }
  }

  int get profileCompletionPercentage {
    int score = 0;
    if (regFullName.isNotEmpty) score += 15;
    if (regIdNumber.isNotEmpty) score += 20;
    if (regPassportNumber.isNotEmpty) score += 15;
    if ((regHasPermit && regPermitNumber.isNotEmpty) || !regHasPermit) {
      score += 20;
    }
    if (regCvFile.isNotEmpty) score += 15;
    if (isPaid) score += 15;
    return score;
  }
}
