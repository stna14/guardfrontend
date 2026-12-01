import '../network/api_client.dart';
import '../network/api_endpoints.dart';

class ApplicationService {
  final ApiClient _apiClient;

  ApplicationService(this._apiClient);

  Future<dynamic> applyToJob(String jobId) {
    return _apiClient.post(ApiEndpoints.applyToJob(jobId));
  }

  Future<dynamic> getMyApplications({String? search, String? status, int? page, int? pageSize}) {
    final queryParams = <String, String>{};
    if (search != null) queryParams['search'] = search;
    if (status != null) queryParams['status'] = status;
    if (page != null) queryParams['page'] = page.toString();
    if (pageSize != null) queryParams['page_size'] = pageSize.toString();

    return _apiClient.get(ApiEndpoints.myApplications, queryParameters: queryParams);
  }

  Future<dynamic> getApplicationDetails(String applicationId) {
    return _apiClient.get(ApiEndpoints.applicationDetails(applicationId));
  }
}
