import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

class ApiService {
  static const String baseUrl = 'https://grmsbackend-67vm.onrender.com';

  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(
      encryptedSharedPreferences: true,
      // Recover gracefully when an app update/device restore leaves an old
      // encrypted preferences blob that can no longer be decrypted.
      resetOnError: true,
    ),
  );

  static const _cachedEmployeeRegistrationStatusKey =
      'cached_employee_registration_status';

  static Future<String?> _getToken() => _storage.read(key: 'auth_token');

  static Future<Map<String, dynamic>> sendSupportMessage(
    String message,
  ) async {
    try {
      final token = await _getToken();
      if (token == null || token.isEmpty) {
        return {'success': false, 'message': 'Not authenticated'};
      }
      final response = await http.post(
        Uri.parse('$baseUrl/api/v1/support/chat'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'message': message}),
      );
      final decoded = jsonDecode(response.body);
      if (response.statusCode >= 200 && response.statusCode < 300) {
        if (decoded is Map<String, dynamic>) return decoded;
        return {'success': true, 'reply': decoded.toString()};
      }
      return {
        'success': false,
        'statusCode': response.statusCode,
        'message': decoded is Map
            ? decoded['detail'] ?? decoded['message'] ?? 'Support request failed'
            : 'Support request failed',
      };
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  /// Pick a file and immediately upload it to R2.
  static Future<Map<String, dynamic>> pickAndUpload({
    List<String>? allowedExtensions,
    bool allowMultiple = false,
  }) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        allowMultiple: allowMultiple,
        type: allowedExtensions == null ? FileType.any : FileType.custom,
        allowedExtensions: allowedExtensions,
      );
      if (result == null || result.files.isEmpty) {
        return {'success': false, 'message': 'No file selected'};
      }

      final urls = <String>[];
      final localPaths = <String>[];
      final fileNames = <String>[];
      for (final file in result.files) {
        final localPath = file.path;
        if (localPath == null) continue;

        final upload = await uploadEmployeeFile(localPath);
        if (upload['success'] != true) {
          return {
            'success': false,
            'message': upload['message'] ?? 'Upload failed',
          };
        }
        urls.add(upload['file_path'] as String);
        localPaths.add(localPath);
        fileNames.add(file.name);
      }

      if (urls.isEmpty) {
        return {'success': false, 'message': 'Invalid file'};
      }
      return {
        'success': true,
        'url': urls.first,
        'urls': urls,
        'localPath': localPaths.first,
        'localPaths': localPaths,
        'fileName': fileNames.first,
        'fileNames': fileNames,
      };
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  // ============================================================
  // NOTIFICATION PREFERENCES
  // ============================================================

  static Future<Map<String, dynamic>> getNotificationPreferences() async {
    try {
      final token = await _storage.read(key: 'auth_token');
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated'};
      }
      final response = await http.get(
        Uri.parse('$baseUrl/api/v1/auth/notification-preferences'),
        headers: {'Authorization': 'Bearer $token'},
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return {'success': true, 'data': data};
      } else {
        return {
          'success': false,
          'message': data['detail'] ?? 'Failed to load preferences',
        };
      }
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> updateNotificationPreferences({
    bool? notificationsEnabled,
    bool? notifyNewJobs,
    bool? notifyApplicationUpdates,
  }) async {
    try {
      final token = await _storage.read(key: 'auth_token');
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated'};
      }
      final body = <String, dynamic>{};
      if (notificationsEnabled != null) {
        body['notifications_enabled'] = notificationsEnabled;
      }
      if (notifyNewJobs != null) body['notify_new_jobs'] = notifyNewJobs;
      if (notifyApplicationUpdates != null) {
        body['notify_application_updates'] = notifyApplicationUpdates;
      }

      final response = await http.patch(
        Uri.parse('$baseUrl/api/v1/auth/notification-preferences'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(body),
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return {'success': true, 'data': data};
      } else {
        return {
          'success': false,
          'message': data['detail'] ?? 'Failed to update preferences',
        };
      }
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  // ============================================================
  // NOTIFICATIONS (real records)
  // ============================================================

  /// List notifications for the current user.
  /// Returns: {success, items: List<Map>, unread_count, total}
  static Future<Map<String, dynamic>> getNotifications({
    bool onlyUnread = false,
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      final token = await _storage.read(key: 'auth_token');
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated'};
      }
      final uri = Uri.parse('$baseUrl/api/v1/notifications').replace(
        queryParameters: {
          'only_unread': onlyUnread.toString(),
          'limit': limit.toString(),
          'offset': offset.toString(),
        },
      );
      final response = await http.get(
        uri,
        headers: {'Authorization': 'Bearer $token'},
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return {
          'success': true,
          'items': data['items'] ?? [],
          'unread_count': data['unread_count'] ?? 0,
          'total': data['total'] ?? 0,
        };
      } else {
        return {
          'success': false,
          'message': data['detail'] ?? 'Failed to load notifications',
        };
      }
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  /// Just the unread count (for the badge).
  static Future<Map<String, dynamic>> getUnreadNotificationCount() async {
    try {
      final token = await _storage.read(key: 'auth_token');
      if (token == null) {
        return {'success': false, 'unread_count': 0};
      }
      final response = await http.get(
        Uri.parse('$baseUrl/api/v1/notifications/unread-count'),
        headers: {'Authorization': 'Bearer $token'},
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return {'success': true, 'unread_count': data['unread_count'] ?? 0};
      }
      return {'success': false, 'unread_count': 0};
    } catch (e) {
      return {'success': false, 'unread_count': 0, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> markNotificationRead(String id) async {
    try {
      final token = await _storage.read(key: 'auth_token');
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated'};
      }
      final response = await http.patch(
        Uri.parse('$baseUrl/api/v1/notifications/$id/read'),
        headers: {'Authorization': 'Bearer $token'},
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return {'success': true, 'unread_count': data['unread_count'] ?? 0};
      }
      return {
        'success': false,
        'message': data['detail'] ?? 'Failed to mark as read',
      };
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> markAllNotificationsRead() async {
    try {
      final token = await _storage.read(key: 'auth_token');
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated'};
      }
      final response = await http.patch(
        Uri.parse('$baseUrl/api/v1/notifications/read-all'),
        headers: {'Authorization': 'Bearer $token'},
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return {'success': true, 'unread_count': 0};
      }
      return {
        'success': false,
        'message': data['detail'] ?? 'Failed to mark all as read',
      };
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> deleteNotification(String id) async {
    try {
      final token = await _storage.read(key: 'auth_token');
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated'};
      }
      final response = await http.delete(
        Uri.parse('$baseUrl/api/v1/notifications/$id'),
        headers: {'Authorization': 'Bearer $token'},
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return {'success': true, 'unread_count': data['unread_count'] ?? 0};
      }
      return {
        'success': false,
        'message': data['detail'] ?? 'Failed to delete',
      };
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  // ============================================================
  // FCM DEVICE TOKEN REGISTRATION
  // ============================================================

  /// Fetch the current device's FCM token and send it to the backend
  /// so this device can receive push notifications.
  ///
  /// Safe to call multiple times — the backend upserts by token.
  /// Never throws. Fire-and-forget is OK.
  static Future<void> registerCurrentDevice() async {
    try {
      final fcmToken = await FirebaseMessaging.instance.getToken();
      if (fcmToken == null || fcmToken.isEmpty) {
        return;
      }
      await registerDeviceToken(fcmToken);
    } catch (e) {
      print('🔔 [FCM] registerCurrentDevice failed: $e');
    }
  }

  /// Send a specific FCM token to the backend.
  /// Returns {success: true, message} on 200, or {success: false, message}.
  static Future<Map<String, dynamic>> registerDeviceToken(String token) async {
    try {
      final authToken = await _storage.read(key: 'auth_token');
      if (authToken == null) {
        return {'success': false, 'message': 'Not authenticated'};
      }

      final platformName = 'android'; // FCM setup is Android-only for now

      final response = await http.post(
        Uri.parse('$baseUrl/api/v1/notifications/register-device'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $authToken',
        },
        body: jsonEncode({'token': token, 'platform': platformName}),
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return {
          'success': true,
          'message': data['message'] ?? 'Device registered',
        };
      }
      return {
        'success': false,
        'message': data['detail'] ?? 'Failed to register device',
      };
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  // ============================================================
  // AUTH
  // ============================================================

  static Future<Map<String, dynamic>> register({
    required String email,
    required String password,
    required String role,
    required String phoneCountryCode,
    required String phoneNumber,
    String otpChannel = 'email',
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/v1/auth/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': email,
          'password': password,
          'role': role,
          'phone': {'country_code': phoneCountryCode, 'number': phoneNumber},
          'otp_channel': otpChannel,
        }),
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return {'success': true, 'message': data['message'] ?? 'OTP sent'};
      } else {
        return {
          'success': false,
          'message': data['detail'] ?? 'Registration failed',
        };
      }
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> verifyEmail({
    required String email,
    required String code,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/v1/auth/verify-email'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'code': code}),
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        // Cache user info for cold-start resume
        if (data['access_token'] != null) {
          await _storage.write(key: 'auth_token', value: data['access_token']);
        }
        if (data['user'] != null) {
          await _storage.write(
            key: 'cached_user',
            value: jsonEncode(data['user']),
          );
        }
        return {
          'success': true,
          'accessToken': data['access_token'],
          'user': data['user'],
        };
      } else {
        return {
          'success': false,
          'message': data['detail'] ?? 'Verification failed',
        };
      }
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> resendVerification({
    required String email,
    String otpChannel = 'email',
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/v1/auth/resend-verification'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'otp_channel': otpChannel}),
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return {'success': true, 'message': data['message'] ?? 'Code resent'};
      } else {
        return {
          'success': false,
          'message': data['detail'] ?? 'Failed to resend',
        };
      }
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<void> setAuthToken(String token) async {
    await _storage.write(key: 'auth_token', value: token);
  }

  static Future<String?> getAuthToken() async {
    return await _storage.read(key: 'auth_token');
  }

  /// Return the user info cached at last login (or null).
  static Future<Map<String, dynamic>?> getCachedUser() async {
    try {
      final raw = await _storage.read(key: 'cached_user');
      if (raw == null || raw.isEmpty) return null;
      return Map<String, dynamic>.from(jsonDecode(raw));
    } catch (_) {
      return null;
    }
  }

  static Future<Map<String, dynamic>?> getCachedRegistrationStatus() async {
    try {
      final raw = await _storage.read(
        key: _cachedEmployeeRegistrationStatusKey,
      );
      if (raw == null || raw.isEmpty) return null;
      return Map<String, dynamic>.from(jsonDecode(raw));
    } catch (_) {
      return null;
    }
  }

  static Future<void> cacheRegistrationStatus(
    Map<String, dynamic> status,
  ) async {
    await _storage.write(
      key: _cachedEmployeeRegistrationStatusKey,
      value: jsonEncode(status),
    );
  }

  static Future<void> cacheRegistrationWizardStep(int step) async {
    final cached = await getCachedRegistrationStatus() ?? <String, dynamic>{};
    await cacheRegistrationStatus({
      ...cached,
      'wizard_step': step,
      'is_complete': cached['is_complete'] ?? false,
      'registration_status': cached['registration_status'] ?? 'draft',
    });
  }

  static Future<void> clearCachedRegistrationStatus() async {
    await _storage.delete(key: _cachedEmployeeRegistrationStatusKey);
  }

  /// Overwrite the cached user info.
  static Future<void> setCachedUser(Map<String, dynamic> user) async {
    await _storage.write(key: 'cached_user', value: jsonEncode(user));
  }

  /// Clear the cached user info (used by logout).
  static Future<void> clearCachedUser() async {
    await _storage.delete(key: 'cached_user');
    await clearCachedRegistrationStatus();
  }

  static Future<void> clearAuthToken() async {
    await _storage.delete(key: 'auth_token');
  }

  static Future<Map<String, dynamic>> login({
    required String identifier,
    required String password,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/v1/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': identifier, 'password': password}),
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        await _storage.write(key: 'auth_token', value: data['access_token']);
        await clearCachedRegistrationStatus();
        // Cache user info so cold starts can resume instantly
        if (data['user'] != null) {
          await _storage.write(
            key: 'cached_user',
            value: jsonEncode(data['user']),
          );
        }
        return {
          'success': true,
          'accessToken': data['access_token'],
          'user': data['user'],
        };
      } else {
        return {'success': false, 'message': data['detail'] ?? 'Login failed'};
      }
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> checkSession() async {
    try {
      final token = await _storage.read(key: 'auth_token');

      if (token == null || token.isEmpty) {
        return {'success': false, 'message': 'No saved session'};
      }

      final response = await http.get(
        Uri.parse('$baseUrl/api/v1/auth/me'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {'success': true, 'user': data};
      }

      if (response.statusCode == 401 || response.statusCode == 403) {
        await _storage.delete(key: 'auth_token');
        await _storage.delete(key: 'cached_user');
        return {'success': false, 'message': 'Session expired'};
      }

      return {'success': false, 'message': 'Unable to verify session'};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> getCurrentUser() async {
    try {
      final token = await _storage.read(key: 'auth_token');
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated'};
      }
      final response = await http.get(
        Uri.parse('$baseUrl/api/v1/auth/me'),
        headers: {'Authorization': 'Bearer $token'},
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return {'success': true, 'user': data};
      } else {
        return {
          'success': false,
          'message': data['detail'] ?? 'Failed to get user',
        };
      }
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<void> logout() async {
    await _storage.delete(key: 'auth_token');
    await _storage.delete(key: 'cached_user');
    await clearCachedRegistrationStatus();
  }

  // ============================================================
  // SUBSCRIPTIONS
  // ============================================================

  static Future<Map<String, dynamic>> getSubscriptionStatus() async {
    try {
      final token = await _storage.read(key: 'auth_token');
      if (token == null || token.isEmpty) {
        return {'success': false, 'message': 'Not authenticated'};
      }
      final response = await http.get(
        Uri.parse('$baseUrl/api/v1/subscriptions/status'),
        headers: {'Authorization': 'Bearer $token'},
      );
      final data = jsonDecode(response.body);
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return {'success': true, 'data': data};
      }
      return {
        'success': false,
        'message': data['detail'] ?? 'Failed to load subscription status',
      };
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> cancelSubscription() async {
    try {
      final token = await _storage.read(key: 'auth_token');
      if (token == null || token.isEmpty) {
        return {'success': false, 'message': 'Not authenticated'};
      }
      final response = await http.post(
        Uri.parse('$baseUrl/api/v1/subscriptions/cancel'),
        headers: {'Authorization': 'Bearer $token'},
      );
      final data = jsonDecode(response.body);
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return {'success': true, 'data': data};
      }
      return {
        'success': false,
        'message': data['detail'] ?? 'Failed to cancel subscription',
      };
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> upgradeSubscription({
    required String tier,
    required double amount,
  }) async {
    try {
      final token = await _storage.read(key: 'auth_token');
      if (token == null || token.isEmpty) {
        return {'success': false, 'message': 'Not authenticated'};
      }
      final response = await http.post(
        Uri.parse('$baseUrl/api/v1/subscriptions/upgrade'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'tier': tier, 'amount': amount}),
      );
      final data = jsonDecode(response.body);
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return {'success': true, 'data': data};
      }
      return {
        'success': false,
        'message': data['detail'] ?? 'Failed to upgrade subscription',
      };
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> activateSubscription({
    required String tier,
    required double amount,
  }) async {
    try {
      final token = await _storage.read(key: 'auth_token');
      if (token == null || token.isEmpty) {
        return {'success': false, 'message': 'Not authenticated'};
      }
      final response = await http.post(
        Uri.parse('$baseUrl/api/v1/subscriptions/activate'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'tier': tier, 'amount': amount}),
      );
      if (response.statusCode == 200) {
        return {'success': true};
      }
      dynamic data;
      try {
        data = jsonDecode(response.body);
      } catch (_) {
        data = null;
      }
      return {
        'success': false,
        'message': data is Map
            ? (data['detail'] ?? 'Failed to activate subscription')
            : 'Failed to activate subscription',
      };
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  // ============================================================
  // ONBOARDING FLAG
  // ============================================================

  static const _onboardingKey = 'onboarding_completed';

  static Future<bool> hasCompletedOnboarding() async {
    return await _storage.read(key: _onboardingKey) == 'true';
  }

  static Future<void> setOnboardingCompleted({bool completed = true}) async {
    if (completed) {
      await _storage.write(key: _onboardingKey, value: 'true');
    } else {
      await _storage.delete(key: _onboardingKey);
    }
  }

  // ============================================================
  // CONFIGURATION – public endpoints
  // ============================================================

  static Future<List<Map<String, dynamic>>> getCountries() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/v1/config/countries'),
        headers: {'Content-Type': 'application/json'},
      );
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        return List<Map<String, dynamic>>.from(data);
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  static Future<List<Map<String, dynamic>>> getFirearms() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/v1/config/firearms'),
      );
      if (response.statusCode == 200) {
        return List<Map<String, dynamic>>.from(
          jsonDecode(response.body) as List,
        );
      }
      debugPrint(
        'getFirearms failed with status ${response.statusCode}: ${response.body}',
      );
      return [];
    } catch (e) {
      debugPrint('getFirearms request failed: $e');
      return [];
    }
  }

  static Future<List<Map<String, dynamic>>> getSkills() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/v1/config/skills'),
      );
      if (response.statusCode == 200) {
        return List<Map<String, dynamic>>.from(
          jsonDecode(response.body) as List,
        );
      }
      debugPrint(
        'getSkills failed with status ${response.statusCode}: ${response.body}',
      );
      return [];
    } catch (e) {
      debugPrint('getSkills request failed: $e');
      return [];
    }
  }

  static Future<Map<String, dynamic>> saveSkills({
    required List<String> skillIds,
  }) async {
    try {
      final token = await _getToken();
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated'};
      }
      final response = await http.post(
        Uri.parse('$baseUrl/api/v1/employee/skills'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'skill_ids': skillIds}),
      );
      final data = jsonDecode(response.body);
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return {'success': true, 'data': data};
      }
      return {
        'success': false,
        'message': data is Map
            ? data['detail'] ?? 'Failed to save skills'
            : 'Failed to save skills',
      };
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<List<Map<String, dynamic>>> getJobCategories() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/v1/config/categories'),
        headers: {'Content-Type': 'application/json'},
      );
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        return List<Map<String, dynamic>>.from(data);
      } else {
        return [];
      }
    } catch (e) {
      return [];
    }
  }

  static Future<List<Map<String, dynamic>>> getDriverPositions(
    String categoryId,
  ) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/v1/config/positions?category_id=$categoryId'),
        headers: {'Content-Type': 'application/json'},
      );
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        return List<Map<String, dynamic>>.from(data);
      } else {
        return [];
      }
    } catch (e) {
      return [];
    }
  }

  // ============================================================
  // EMPLOYEE PROFILE & REGISTRATION
  // ============================================================

  static Future<Map<String, dynamic>> getEmployeeProfile() async {
    try {
      final token = await _storage.read(key: 'auth_token');
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated'};
      }
      final response = await http.get(
        Uri.parse('$baseUrl/api/v1/employee/profile'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {'success': true, 'data': data};
      } else {
        return {'success': false, 'message': 'Failed to load profile'};
      }
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> savePersonalDetails({
    required String fullName,
    required String gender,
    required String dateOfBirth,
    required String phone,
    required String email,
    required String countryId,
    required String regionName,
    required String physicalAddress,
    int yearsOfExperience = 0,
    String? profilePhotoDocumentId,
  }) async {
    try {
      final token = await _storage.read(key: 'auth_token');
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated'};
      }
      final response = await http.post(
        Uri.parse('$baseUrl/api/v1/employee/personal-details'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'full_name': fullName,
          'gender': gender,
          'date_of_birth': dateOfBirth,
          'phone': phone,
          'email': email,
          'country_id': countryId,
          'region_name': regionName,
          'physical_address': physicalAddress,
          'years_of_experience': yearsOfExperience,
          'profile_photo_document_id': profilePhotoDocumentId,
        }),
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return {'success': true, 'data': data};
      } else {
        return {
          'success': false,
          'message': data['detail'] ?? 'Failed to save',
        };
      }
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  // ============================================================
  // Identification
  // ============================================================
  static Future<Map<String, dynamic>> saveIdentification({
    required String idType,
    required String idNumber,
    String? idFrontImage,
  }) async {
    try {
      final token = await _storage.read(key: 'auth_token');
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated'};
      }
      final response = await http.post(
        Uri.parse('$baseUrl/api/v1/employee/identification'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'id_type': idType,
          'id_number': idNumber,
          'id_front_image': idFrontImage,
        }),
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return {'success': true, 'data': data};
      } else {
        return {
          'success': false,
          'message': data['detail'] ?? 'Failed to save',
        };
      }
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  // Existing document-management flow still edits NIDA front and back separately.
  static Future<Map<String, dynamic>> saveNidaDocuments({
    String? nidaNumber,
    String? nidaFrontImage,
    String? nidaBackImage,
  }) async {
    try {
      final token = await _storage.read(key: 'auth_token');
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated'};
      }
      final response = await http.post(
        Uri.parse('$baseUrl/api/v1/employee/nida'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'nida_number': nidaNumber,
          'nida_front_image': nidaFrontImage,
          'nida_back_image': nidaBackImage,
        }),
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return {'success': true, 'data': data};
      } else {
        return {
          'success': false,
          'message': data['detail'] ?? 'Failed to save',
        };
      }
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> savePermit({
    required bool hasPermit,
    required List<String> firearmIds,
    String? permitNumber,
    String? permitExpiryDate,
    String? permitImage,
  }) async {
    try {
      final token = await _getToken();
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated'};
      }
      final response = await http.post(
        Uri.parse('$baseUrl/api/v1/employee/permit'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'has_permit': hasPermit,
          'permit_number': hasPermit ? permitNumber : null,
          'permit_expiry_date': hasPermit ? permitExpiryDate : null,
          'permit_image': hasPermit ? permitImage : null,
          'firearm_ids': hasPermit ? firearmIds : <String>[],
        }),
      );
      final data = jsonDecode(response.body);
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return {'success': true, 'data': data};
      } else {
        return {
          'success': false,
          'message': data['detail'] ?? 'Failed to save',
        };
      }
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> uploadEmployeeFile(
    String filePath,
  ) async {
    try {
      final token = await _storage.read(key: 'auth_token');
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated'};
      }
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/api/v1/uploads/employee'),
      );
      request.headers['Authorization'] = 'Bearer $token';
      request.files.add(await http.MultipartFile.fromPath('file', filePath));
      final response = await request.send();
      final responseData = await response.stream.bytesToString();
      if (response.statusCode == 201) {
        final data = jsonDecode(responseData);
        return {'success': true, 'file_path': data['file_path']};
      } else {
        final data = jsonDecode(responseData);
        return {'success': false, 'message': data['detail'] ?? 'Upload failed'};
      }
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> saveDocuments({
    required String? cvFile,
    required List<String> academicCerts,
    required List<String> tradeCerts,
  }) async {
    try {
      final token = await _storage.read(key: 'auth_token');
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated'};
      }
      final response = await http.post(
        Uri.parse('$baseUrl/api/v1/employee/documents'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'cv_file': cvFile,
          'academic_certs': academicCerts,
          'trade_certs': tradeCerts,
        }),
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return {'success': true, 'data': data};
      } else {
        return {
          'success': false,
          'message': data['detail'] ?? 'Failed to save',
        };
      }
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  // ============================================================
  // EMPLOYER REGISTRATION
  // ============================================================

  static Future<Map<String, dynamic>> registerEmployer({
    required String type,
  }) async {
    try {
      final token = await _storage.read(key: 'auth_token');
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated'};
      }
      final response = await http.post(
        Uri.parse('$baseUrl/api/v1/employer/register'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'type': type}),
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return {
          'success': true,
          'profile_id': data['profile_id'],
          'message': data['message'],
        };
      } else {
        return {
          'success': false,
          'message': data['detail'] ?? 'Failed to register employer',
        };
      }
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> saveCompanyDetails({
    required String companyName,
    required String contactPersonName,
    required String contactPersonPosition,
    required String phone,
    required String email,
    required String address,
    String? website,
    required String countryId,
    required String regionName,
    String? businessLicenseDocumentId,
  }) async {
    try {
      final token = await _storage.read(key: 'auth_token');
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated'};
      }
      final response = await http.patch(
        Uri.parse('$baseUrl/api/v1/employer/company-details'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'company_name': companyName,
          'contact_person_name': contactPersonName,
          'contact_person_position': contactPersonPosition,
          'phone': phone,
          'email': email,
          'company_email': email,
          'address': address,
          'website': website,
          'country_id': countryId,
          'region_name': regionName,
          'business_license_document_id': businessLicenseDocumentId,
        }),
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return {'success': true, 'data': data};
      } else {
        return {
          'success': false,
          'message': data['detail'] ?? 'Failed to save company details',
        };
      }
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> saveIndividualDetails({
    required String fullName,
    String? nidaNumber,
    required String phone,
    required String email,
    required String address,
    String? website,
    required String countryId,
    required String regionName,
    String? businessLicenseDocumentId,
  }) async {
    try {
      final token = await _storage.read(key: 'auth_token');
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated'};
      }
      final response = await http.patch(
        Uri.parse('$baseUrl/api/v1/employer/individual-details'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'full_name': fullName,
          'nida_number': nidaNumber,
          'phone': phone,
          'email': email,
          'address': address,
          'website': website,
          'country_id': countryId,
          'region_name': regionName,
          'business_license_document_id': businessLicenseDocumentId,
        }),
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return {'success': true, 'data': data};
      } else {
        return {
          'success': false,
          'message': data['detail'] ?? 'Failed to save individual details',
        };
      }
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> getEmployerRegistrationStatus() async {
    try {
      final token = await _storage.read(key: 'auth_token');
      if (token == null) {
        return {
          'is_complete': false,
          'profile_completion_percent': 0.0,
          'registration_status': 'not_started',
          'wizard_step': 1,
        };
      }
      final response = await http.get(
        Uri.parse('$baseUrl/api/v1/employer/registration-status'),
        headers: {'Authorization': 'Bearer $token'},
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return {
          'is_complete': data['is_complete'] ?? false,
          'profile_completion_percent':
              data['profile_completion_percent'] ?? 0.0,
          'registration_status': data['registration_status'] ?? 'not_started',
          'wizard_step': data['wizard_step'] ?? 1,
        };
      } else {
        return {
          'is_complete': false,
          'message': data['detail'] ?? 'Failed to get status',
          'wizard_step': 1,
        };
      }
    } catch (e) {
      return {'is_complete': false, 'message': e.toString(), 'wizard_step': 1};
    }
  }

  static Future<Map<String, dynamic>> getEmployerProfile() async {
    try {
      final token = await _storage.read(key: 'auth_token');
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated'};
      }
      final response = await http.get(
        Uri.parse('$baseUrl/api/v1/employer/profile'),
        headers: {'Authorization': 'Bearer $token'},
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return {'success': true, 'data': data['data']};
      } else {
        return {
          'success': false,
          'message': data['detail'] ?? 'Failed to load employer profile',
        };
      }
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> submitEmployerRegistration({
    required bool termsAccepted,
    required bool privacyAccepted,
  }) async {
    try {
      final token = await _storage.read(key: 'auth_token');
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated'};
      }
      final response = await http.post(
        Uri.parse('$baseUrl/api/v1/employer/submit'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'terms_accepted': termsAccepted,
          'privacy_accepted': privacyAccepted,
        }),
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return {'success': true, 'message': data['message']};
      } else {
        return {
          'success': false,
          'message': data['detail'] ?? 'Failed to submit registration',
        };
      }
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> updateEmployerDocument({
    required String documentId,
  }) async {
    try {
      final token = await _storage.read(key: 'auth_token');
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated'};
      }
      final response = await http.patch(
        Uri.parse('$baseUrl/api/v1/employer/documents?document_id=$documentId'),
        headers: {'Authorization': 'Bearer $token'},
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return {'success': true, 'message': data['message']};
      } else {
        return {
          'success': false,
          'message': data['detail'] ?? 'Failed to update document',
        };
      }
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  // ============================================================
  // EMPLOYEE REGISTRATION STATUS
  // ============================================================

  static Future<Map<String, dynamic>> getRegistrationStatus() async {
    final cached = await getCachedRegistrationStatus();
    try {
      final token = await _storage.read(key: 'auth_token');
      if (token == null || token.isEmpty) {
        if (cached != null) return {...cached, 'from_cache': true};
        return {
          'is_complete': false,
          'registration_status': 'draft',
          'wizard_step': 1,
        };
      }
      final response = await http.get(
        Uri.parse('$baseUrl/api/v1/employee/registration-status'),
        headers: {'Authorization': 'Bearer $token'},
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        final status = <String, dynamic>{
          'is_complete': data['is_complete'] ?? false,
          'profile_completion_percent': data['profile_completion_percent'] ?? 0,
          'registration_status': data['registration_status'] ?? 'not_started',
          'wizard_step': data['wizard_step'] ?? cached?['wizard_step'] ?? 1,
        };
        await cacheRegistrationStatus(status);
        return status;
      } else {
        if (cached != null) {
          return {
            ...cached,
            'from_cache': true,
            'message': data['detail'] ?? 'Failed to get status',
          };
        }
        return {
          'is_complete': false,
          'registration_status': 'draft',
          'message': data['detail'] ?? 'Failed to get status',
          'wizard_step': 1,
        };
      }
    } catch (e) {
      if (cached != null) {
        return {...cached, 'from_cache': true, 'message': e.toString()};
      }
      return {
        'is_complete': false,
        'registration_status': 'draft',
        'message': e.toString(),
        'wizard_step': 1,
      };
    }
  }

  // ============================================================
  // EMPLOYEE — SELF VERIFICATION
  // ============================================================

  /// Fetch the employee's own verification status.
  /// Returns {success: true, data: {user_id, role, overall_status,
  /// is_fully_verified, documents: [...]}} on success.
  static Future<Map<String, dynamic>> getMyVerification() async {
    try {
      final token = await _storage.read(key: 'auth_token');
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated'};
      }
      final response = await http.get(
        Uri.parse('$baseUrl/api/v1/employee/verification'),
        headers: {'Authorization': 'Bearer $token'},
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return {'success': true, 'data': data};
      }
      return {
        'success': false,
        'message': data['detail'] ?? 'Failed to load verification',
      };
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  // ============================================================
  // EMPLOYER — SELF VERIFICATION (NEW)
  // ============================================================

  /// Fetch the employer's own verification status.
  /// Returns {success: true, data: {user_id, role, overall_status,
  /// is_fully_verified, documents: [...]}} on success.
  static Future<Map<String, dynamic>> getEmployerVerification() async {
    try {
      final token = await _storage.read(key: 'auth_token');
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated'};
      }
      final response = await http.get(
        Uri.parse('$baseUrl/api/v1/employer/verification'),
        headers: {'Authorization': 'Bearer $token'},
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return {'success': true, 'data': data};
      }
      return {
        'success': false,
        'message': data['detail'] ?? 'Failed to load verification',
      };
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  // ============================================================
  // JOBS API (EMPLOYEE)
  // ============================================================

  static Future<Map<String, dynamic>> getJobs({
    String? categoryId,
    String? countryId,
    String sortBy = 'newest',
    String? search,
    int limit = 20,
    int offset = 0,
  }) async {
    try {
      final token = await _storage.read(key: 'auth_token');
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated'};
      }

      final queryParams = <String, String>{};
      if (categoryId != null) queryParams['category_id'] = categoryId;
      if (countryId != null) queryParams['country_id'] = countryId;
      if (search != null && search.isNotEmpty) queryParams['search'] = search;
      queryParams['sort_by'] = sortBy;
      queryParams['limit'] = limit.toString();
      queryParams['offset'] = offset.toString();

      final uri = Uri.parse('$baseUrl/api/v1/jobs')
          .replace(queryParameters: queryParams);

      final response = await http.get(
        uri,
        headers: {'Authorization': 'Bearer $token'},
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        return {'success': true, 'data': data};
      } else {
        return {
          'success': false,
          'message': data['detail'] ?? 'Failed to load jobs',
        };
      }
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> getJobDetail(String jobId) async {
    try {
      final token = await _storage.read(key: 'auth_token');
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated'};
      }

      final response = await http.get(
        Uri.parse('$baseUrl/api/v1/jobs/$jobId'),
        headers: {'Authorization': 'Bearer $token'},
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        return {'success': true, 'data': data};
      } else {
        return {
          'success': false,
          'message': data['detail'] ?? 'Failed to load job details',
        };
      }
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> getEmployeeProfileById(
    String employeeId,
  ) async {
    try {
      final token = await _storage.read(key: 'auth_token');
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated'};
      }
      final response = await http.get(
        Uri.parse('$baseUrl/api/v1/employer/employee/$employeeId/profile'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {'success': true, 'data': data};
      }
      return {'success': false, 'message': 'Failed to load employee profile'};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  // ============================================================
  // JOB APPLICATIONS (EMPLOYEE)
  // ============================================================

  static Future<Map<String, dynamic>> applyToJob(String jobId) async {
    try {
      final token = await _storage.read(key: 'auth_token');
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated'};
      }

      final response = await http.post(
        Uri.parse('$baseUrl/api/v1/applications/'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'job_id': jobId}),
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 200 || response.statusCode == 201) {
        return {'success': true, 'data': data};
      } else {
        return {
          'success': false,
          'message': data['detail'] ?? 'Failed to apply',
        };
      }
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> getMyApplications() async {
    try {
      final token = await _storage.read(key: 'auth_token');
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated'};
      }

      final response = await http.get(
        Uri.parse('$baseUrl/api/v1/applications/'),
        headers: {'Authorization': 'Bearer $token'},
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return {'success': true, 'data': data};
      } else {
        return {
          'success': false,
          'message': data['detail'] ?? 'Failed to load applications',
        };
      }
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  // ============================================================
  // SAVED JOBS
  // ============================================================

  static Future<Map<String, dynamic>> getSavedJobIds() async {
    try {
      final token = await _storage.read(key: 'auth_token');
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated'};
      }

      final response = await http.get(
        Uri.parse('$baseUrl/api/v1/saved-jobs/'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'savedJobIds': List<String>.from(data['saved_job_ids'] ?? []),
        };
      } else {
        return {'success': false, 'message': 'Failed to load saved jobs'};
      }
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> toggleSavedJob(String jobId) async {
    try {
      final token = await _storage.read(key: 'auth_token');
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated'};
      }

      final response = await http.post(
        Uri.parse('$baseUrl/api/v1/saved-jobs/$jobId/toggle'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {'success': true, 'saved': data['saved']};
      } else {
        return {'success': false, 'message': 'Failed to toggle saved job'};
      }
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  // ============================================================
  // CHANGE EMAIL
  // ============================================================

  static Future<Map<String, dynamic>> initiateEmailChange(
    String newEmail,
  ) async {
    try {
      final token = await _storage.read(key: 'auth_token');
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated'};
      }

      final response = await http.post(
        Uri.parse('$baseUrl/api/v1/auth/change-email/initiate'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'new_email': newEmail}),
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return {'success': true, 'message': data['message']};
      } else {
        return {
          'success': false,
          'message': data['detail'] ?? 'Failed to send OTP',
        };
      }
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> confirmEmailChange(
    String newEmail,
    String code,
  ) async {
    try {
      final token = await _storage.read(key: 'auth_token');
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated'};
      }

      final response = await http.post(
        Uri.parse('$baseUrl/api/v1/auth/change-email/confirm'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'new_email': newEmail, 'code': code}),
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return {'success': true, 'message': data['message']};
      } else {
        return {
          'success': false,
          'message': data['detail'] ?? 'Verification failed',
        };
      }
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  // ============================================================
  // CHANGE PHONE
  // ============================================================

  static Future<Map<String, dynamic>> changePhone({
    required String countryCode,
    required String phoneNumber,
  }) async {
    try {
      final token = await _storage.read(key: 'auth_token');
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated'};
      }

      final response = await http.post(
        Uri.parse('$baseUrl/api/v1/auth/change-phone'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'new_phone': {'country_code': countryCode, 'number': phoneNumber},
        }),
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return {'success': true, 'message': data['message']};
      } else {
        return {
          'success': false,
          'message': data['detail'] ?? 'Failed to change phone',
        };
      }
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  // ============================================================
  // ACCOUNT MANAGEMENT
  // ============================================================

  static Future<Map<String, dynamic>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      final token = await _storage.read(key: 'auth_token');
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated'};
      }
      final response = await http.post(
        Uri.parse('$baseUrl/api/v1/auth/change-password'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'current_password': currentPassword,
          'new_password': newPassword,
        }),
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return {
          'success': true,
          'message': data['message'] ?? 'Password changed',
        };
      } else {
        return {
          'success': false,
          'message': data['detail'] ?? 'Failed to change',
        };
      }
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> forgotPassword({
    required String email,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/v1/auth/forgot-password'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email}),
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return {
          'success': true,
          'message': data['message'] ?? 'Reset link sent',
        };
      } else {
        return {
          'success': false,
          'message': data['detail'] ?? 'Failed to send',
        };
      }
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> resetPassword({
    required String token,
    required String newPassword,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/v1/auth/reset-password'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'token': token, 'new_password': newPassword}),
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return {
          'success': true,
          'message': data['message'] ?? 'Password reset',
        };
      } else {
        return {
          'success': false,
          'message': data['detail'] ?? 'Failed to reset',
        };
      }
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> deleteAccount() async {
    try {
      final token = await _storage.read(key: 'auth_token');
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated'};
      }
      final response = await http.delete(
        Uri.parse('$baseUrl/api/v1/auth/delete-account'),
        headers: {'Authorization': 'Bearer $token'},
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        await _storage.delete(key: 'auth_token');
        await _storage.delete(key: 'cached_user');
        return {
          'success': true,
          'message': data['message'] ?? 'Account deleted',
        };
      } else {
        return {
          'success': false,
          'message': data['detail'] ?? 'Failed to delete',
        };
      }
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  // ============================================================
  // EMPLOYER JOB MANAGEMENT
  // ============================================================

  static Future<List<Map<String, dynamic>>> getRegions(String countryId) async {
    try {
      final token = await _storage.read(key: 'auth_token');
      if (token == null) {
        return [];
      }
      final response = await http.get(
        Uri.parse('$baseUrl/api/v1/config/regions?country_id=$countryId'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        return List<Map<String, dynamic>>.from(data);
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  static Future<Map<String, dynamic>> createJob({
    required String title,
    required String description,
    String? requirements,
    required String countryId,
    String? regionId,
    String? regionName,
    required String location,
    required int totalVacancies,
    required String applicationDeadline,
    required String employmentType,
    required String status,
    List<String> requiredSkills = const [],
  }) async {
    try {
      final token = await _storage.read(key: 'auth_token');
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated'};
      }

      final body = {
        'title': title,
        'description': description,
        'requirements_description': requirements,
        'country_id': countryId,
        'location': location,
        'total_vacancies': totalVacancies,
        'application_deadline': applicationDeadline,
        'employment_type': employmentType,
        'status': status,
        'required_skills': requiredSkills,
      };

      if (regionName != null && regionName.isNotEmpty) {
        body['region_name'] = regionName;
      } else if (regionId != null && regionId.isNotEmpty) {
        body['region_id'] = regionId;
      }

      final response = await http.post(
        Uri.parse('$baseUrl/api/v1/employer/jobs'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(body),
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 201) {
        return {
          'success': true,
          'id': data['id'],
          'job_reference': data['job_reference'],
        };
      } else {
        return {
          'success': false,
          'message': data['detail'] ?? 'Failed to create job',
        };
      }
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> updateJobStatus({
    required String jobId,
    required String status,
  }) async {
    try {
      final token = await _storage.read(key: 'auth_token');
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated'};
      }
      final response = await http.patch(
        Uri.parse('$baseUrl/api/v1/employer/jobs/$jobId/status'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'status': status}),
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return {'success': true, 'message': data['message']};
      } else {
        return {
          'success': false,
          'message': data['detail'] ?? 'Failed to update status',
        };
      }
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> getEmployerJobs({
    String? status,
    String? search,
    int page = 1,
    int limit = 20,
  }) async {
    try {
      final token = await _storage.read(key: 'auth_token');
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated'};
      }
      final queryParams = <String, String>{};
      if (status != null) queryParams['status'] = status;
      if (search != null && search.isNotEmpty) queryParams['search'] = search;
      queryParams['page'] = page.toString();
      queryParams['limit'] = limit.toString();

      final uri = Uri.parse('$baseUrl/api/v1/employer/jobs')
          .replace(queryParameters: queryParams);

      final response = await http.get(
        uri,
        headers: {'Authorization': 'Bearer $token'},
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return {
          'success': true,
          'items': data['items'] ?? [],
          'total': data['total'] ?? 0,
          'page': data['page'] ?? 1,
          'limit': data['limit'] ?? 20,
        };
      } else {
        return {
          'success': false,
          'message': data['detail'] ?? 'Failed to load jobs',
        };
      }
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> getEmployerApplications({
    String? jobId,
    String? status,
  }) async {
    try {
      final token = await _storage.read(key: 'auth_token');
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated'};
      }
      final queryParams = <String, String>{};
      if (jobId != null) queryParams['job_id'] = jobId;
      if (status != null) queryParams['status'] = status;

      final uri = Uri.parse('$baseUrl/api/v1/employer/applications')
          .replace(queryParameters: queryParams);

      final response = await http.get(
        uri,
        headers: {'Authorization': 'Bearer $token'},
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return {'success': true, 'applications': data};
      } else {
        return {
          'success': false,
          'message': data['detail'] ?? 'Failed to load applications',
        };
      }
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> updateApplicationStatus({
    required String applicationId,
    required String status,
  }) async {
    try {
      final token = await _storage.read(key: 'auth_token');
      if (token == null) {
        return {'success': false, 'message': 'Not authenticated'};
      }
      final response = await http.patch(
        Uri.parse(
          '$baseUrl/api/v1/employer/applications/$applicationId/status',
        ),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'status': status}),
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return {'success': true, 'message': data['message']};
      } else {
        return {
          'success': false,
          'message': data['detail'] ?? 'Failed to update application status',
        };
      }
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }
}
