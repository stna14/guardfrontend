import '../network/api_client.dart';
import '../network/api_endpoints.dart';

class EmployerRegistrationService {
  final ApiClient _apiClient;

  EmployerRegistrationService(this._apiClient);

  Future<dynamic> registerEmployer(Map<String, dynamic> data) {
    return _apiClient.post(ApiEndpoints.employerRegistration, body: data);
  }

  Future<dynamic> getRegistrationStatus() {
    return _apiClient.get(ApiEndpoints.employerRegistrationMe);
  }

  Future<dynamic> updateCompanyInformation(Map<String, dynamic> data) {
    return _apiClient.patch(ApiEndpoints.employerCompanyInfo, body: data);
  }

  Future<dynamic> updateAddress(Map<String, dynamic> data) {
    return _apiClient.patch(ApiEndpoints.employerAddress, body: data);
  }

  Future<dynamic> updateRepresentative(Map<String, dynamic> data) {
    return _apiClient.patch(ApiEndpoints.employerRepresentative, body: data);
  }

  Future<dynamic> updateDocuments(List<String> documentIds) {
    return _apiClient.patch(
      ApiEndpoints.employerDocuments,
      body: {'document_ids': documentIds},
    );
  }

  Future<dynamic> getRegistrationReview() {
    return _apiClient.get(ApiEndpoints.employerRegistrationReview);
  }

  Future<dynamic> submitRegistration({required bool termsAccepted, required bool privacyAccepted}) {
    return _apiClient.post(
      ApiEndpoints.employerRegistrationSubmit,
      body: {
        'terms_accepted': termsAccepted,
        'privacy_accepted': privacyAccepted,
      },
    );
  }
}