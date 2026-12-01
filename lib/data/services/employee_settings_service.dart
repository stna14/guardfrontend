import '../network/api_client.dart';
import '../network/api_endpoints.dart';

class EmployeeSettingsService {
  final ApiClient _apiClient;

  EmployeeSettingsService(this._apiClient);

  Future<dynamic> getSettings() {
    return _apiClient.get(ApiEndpoints.employeeSettings);
  }

  Future<dynamic> updateSettings({
    required bool jobNotifications,
    required bool applicationNotifications,
    required bool pushNotifications,
  }) {
    return _apiClient.patch(
      ApiEndpoints.employeeSettings,
      body: {
        'job_notifications': jobNotifications,
        'application_notifications': applicationNotifications,
        'push_notifications': pushNotifications,
      },
    );
  }
}
