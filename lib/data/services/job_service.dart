import '../network/api_client.dart';
import '../network/api_endpoints.dart';

class JobService {
  final ApiClient _apiClient;

  JobService(this._apiClient);

  Future<dynamic> getEmployeeHome() {
    return _apiClient.get(ApiEndpoints.employeeHome);
  }

  Future<dynamic> getJobs({
    String? search,
    String? driverCategoryId,
    String? driverPositionId,
    String? country,
    String? region,
    String? experienceLevel,
    String? educationLevel,
    String? contractTypeId,
    bool? accommodationProvided,
    bool? transportProvided,
    bool? foodProvided,
    bool? drivingLicenceRequired,
    String? sort,
    int? page,
    int? pageSize,
  }) {
    final queryParams = <String, String>{};
    if (search != null) queryParams['search'] = search;
    if (driverCategoryId != null) queryParams['driver_category_id'] = driverCategoryId;
    if (driverPositionId != null) queryParams['driver_position_id'] = driverPositionId;
    if (country != null) queryParams['country'] = country;
    if (region != null) queryParams['region'] = region;
    if (experienceLevel != null) queryParams['experience_level'] = experienceLevel;
    if (educationLevel != null) queryParams['education_level'] = educationLevel;
    if (contractTypeId != null) queryParams['contract_type_id'] = contractTypeId;
    if (accommodationProvided != null) queryParams['accommodation_provided'] = accommodationProvided.toString();
    if (transportProvided != null) queryParams['transport_provided'] = transportProvided.toString();
    if (foodProvided != null) queryParams['food_provided'] = foodProvided.toString();
    if (drivingLicenceRequired != null) queryParams['driving_licence_required'] = drivingLicenceRequired.toString();
    if (sort != null) queryParams['sort'] = sort;
    if (page != null) queryParams['page'] = page.toString();
    if (pageSize != null) queryParams['page_size'] = pageSize.toString();

    return _apiClient.get(ApiEndpoints.jobs, queryParameters: queryParams);
  }

  Future<dynamic> getJobDetails(String jobId) {
    return _apiClient.get(ApiEndpoints.jobDetails(jobId));
  }

  Future<dynamic> getJobCategory(String categoryId) {
    return _apiClient.get(ApiEndpoints.jobCategories(categoryId));
  }

  Future<dynamic> getSavedJobs({String? search, int? page, int? pageSize}) {
    final queryParams = <String, String>{};
    if (search != null) queryParams['search'] = search;
    if (page != null) queryParams['page'] = page.toString();
    if (pageSize != null) queryParams['page_size'] = pageSize.toString();

    return _apiClient.get(ApiEndpoints.savedJobs, queryParameters: queryParams);
  }

  Future<dynamic> saveJob(String jobId) {
    return _apiClient.post(ApiEndpoints.savedJobToggle(jobId));
  }

  Future<dynamic> unsaveJob(String jobId) {
    return _apiClient.delete(ApiEndpoints.savedJobToggle(jobId));
  }
}
