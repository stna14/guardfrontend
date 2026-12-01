import '../network/api_client.dart';
import '../network/api_endpoints.dart';

class EmployeeRegistrationService {
  final ApiClient _apiClient;

  EmployeeRegistrationService(this._apiClient);

  Future<dynamic> registerEmployee(Map<String, dynamic> data) {
    return _apiClient.post(ApiEndpoints.employeeRegistration, body: data);
  }

  Future<dynamic> getRegistrationStatus() {
    return _apiClient.get(ApiEndpoints.employeeRegistrationMe);
  }

  Future<dynamic> updatePersonalInformation(Map<String, dynamic> data) {
    return _apiClient.patch(ApiEndpoints.employeePersonalInfo, body: data);
  }

  Future<dynamic> updateIdentification(Map<String, dynamic> data) {
    return _apiClient.patch(ApiEndpoints.employeeIdentification, body: data);
  }

  Future<dynamic> updateProfessionalInformation(Map<String, dynamic> data) {
    return _apiClient.patch(ApiEndpoints.employeeProfessionalInfo, body: data);
  }

  Future<dynamic> updateDrivingInformation(Map<String, dynamic> data) {
    return _apiClient.patch(ApiEndpoints.employeeDrivingInfo, body: data);
  }

  Future<dynamic> updateDocuments(List<String> documentIds) {
    return _apiClient.patch(
      ApiEndpoints.employeeDocuments,
      body: {'document_ids': documentIds},
    );
  }

  Future<dynamic> getRegistrationReview() {
    return _apiClient.get(ApiEndpoints.employeeRegistrationReview);
  }

  Future<dynamic> submitRegistration({required bool termsAccepted, required bool privacyAccepted}) {
    return _apiClient.post(
      ApiEndpoints.employeeRegistrationSubmit,
      body: {
        'terms_accepted': termsAccepted,
        'privacy_accepted': privacyAccepted,
      },
    );
  }

  Future<dynamic> requestCorrections(Map<String, dynamic> data) {
    return _apiClient.post(ApiEndpoints.employeeRegistrationCorrections, body: data);
  }
}
