class ApiEndpoints {
  // Base URLs (Change according to environment)
  static const String baseUrl = 'https://api.example.com/v1';

  // Auth & Users
  static const String auth = '/auth';
  static const String users = '/users';

  // Employee Registration
  static const String employeeRegistration = '/registrations/employees';
  static const String employeeRegistrationMe = '/registrations/employees/me';
  static const String employeePersonalInfo = '$employeeRegistrationMe/personal-information';
  static const String employeeIdentification = '$employeeRegistrationMe/identification';
  static const String employeeProfessionalInfo = '$employeeRegistrationMe/professional-information';
  static const String employeeDrivingInfo = '$employeeRegistrationMe/driving-information';
  static const String employeeDocuments = '$employeeRegistrationMe/documents';
  static const String employeeRegistrationReview = '$employeeRegistrationMe/review';
  static const String employeeRegistrationSubmit = '$employeeRegistrationMe/submit';
  static const String employeeRegistrationCorrections = '$employeeRegistrationMe/corrections';

  // Employer Registration
  static const String employerRegistration = '/registrations/employers';
  static const String employerRegistrationMe = '/registrations/employers/me';
  static const String employerCompanyInfo = '$employerRegistrationMe/company-information';
  static const String employerAddress = '$employerRegistrationMe/address';
  static const String employerRepresentative = '$employerRegistrationMe/representative';
  static const String employerDocuments = '$employerRegistrationMe/documents';
  static const String employerRegistrationReview = '$employerRegistrationMe/review';
  static const String employerRegistrationSubmit = '$employerRegistrationMe/submit';

  // Employee Home
  static const String employeeHome = '/employee/home';

  // Jobs Discovery
  static const String jobs = '/jobs';
  static String jobDetails(String jobId) => '/jobs/$jobId';
  static String jobCategories(String categoryId) => '/jobs/categories/$categoryId';

  // Saved Jobs
  static const String savedJobs = '/saved-jobs';
  static String savedJobToggle(String jobId) => '/saved-jobs/$jobId';

  // Applications
  static String applyToJob(String jobId) => '/jobs/$jobId/applications';
  static const String myApplications = '/applications/me';
  static String applicationDetails(String applicationId) => '/applications/me/$applicationId';

  // Employee Profile
  static const String employeeProfile = '/employees/me';
  static const String profilePersonalInfo = '$employeeProfile/personal-information';
  static const String profileIdentification = '$employeeProfile/identification';
  static const String profileProfessionalInfo = '$employeeProfile/professional-information';
  static const String profileDrivingInfo = '$employeeProfile/driving-information';
  static const String profileCompletion = '$employeeProfile/profile-completion';
  static const String profileVerificationStatus = '$employeeProfile/verification-status';

  // Assignments
  static const String myAssignments = '/employees/me/assignments';
  static String assignmentDetails(String assignmentId) => '/employees/me/assignments/$assignmentId';

  // Employee Settings
  static const String employeeSettings = '/employee/settings';

  // Shared
  static const String payments = '/payments';
  static const String documents = '/documents';
  static const String notifications = '/notifications';
  static const String config = '/config';
  static const String publicSettings = '/settings/public';
}
