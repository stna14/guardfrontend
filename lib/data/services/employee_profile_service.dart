import '../network/api_client.dart';
import '../network/api_endpoints.dart';

class EmployeeProfileService {
  final ApiClient _apiClient;

  EmployeeProfileService(this._apiClient);

  Future<dynamic> getProfile() {
    return _apiClient.get(ApiEndpoints.employeeProfile);
  }

  Future<dynamic> updatePersonalInformation(Map<String, dynamic> data) {
    return _apiClient.patch(ApiEndpoints.profilePersonalInfo, body: data);
  }

  Future<dynamic> updateIdentification(Map<String, dynamic> data) {
    return _apiClient.patch(ApiEndpoints.profileIdentification, body: data);
  }

  Future<dynamic> updateProfessionalInformation(Map<String, dynamic> data) {
    return _apiClient.patch(ApiEndpoints.profileProfessionalInfo, body: data);
  }

  Future<dynamic> updateDrivingInformation(Map<String, dynamic> data) {
    return _apiClient.patch(ApiEndpoints.profileDrivingInfo, body: data);
  }

  Future<dynamic> getProfileCompletion() {
    return _apiClient.get(ApiEndpoints.profileCompletion);
  }

  Future<dynamic> getVerificationStatus() {
    return _apiClient.get(ApiEndpoints.profileVerificationStatus);
  }

  Future<dynamic> getAssignments() {
    return _apiClient.get(ApiEndpoints.myAssignments);
  }

  Future<dynamic> getAssignmentDetails(String assignmentId) {
    return _apiClient.get(ApiEndpoints.assignmentDetails(assignmentId));
  }
}
