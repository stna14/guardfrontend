enum ApplicationStatus {
  submitted,
  underReview,
  accepted,
  failed,
}

class ApplicationItem {
  final String id;
  final String referenceNumber;
  final String jobId;
  final String jobTitle;
  final String location;
  final String appliedDate;
  final ApplicationStatus status;

  ApplicationItem({
    required this.id,
    required this.referenceNumber,
    required this.jobId,
    required this.jobTitle,
    required this.location,
    required this.appliedDate,
    required this.status,
  });

  String get statusText {
    switch (status) {
      case ApplicationStatus.submitted:
        return 'Submitted';
      case ApplicationStatus.underReview:
        return 'Under Review';
      case ApplicationStatus.accepted:
        return 'Accepted';
      case ApplicationStatus.failed:
        return 'Failed';
    }
  }

  factory ApplicationItem.fromJson(Map<String, dynamic> json) {
    String statusStr = json['status'] ?? 'submitted';
    ApplicationStatus statusEnum;
    switch (statusStr) {
      case 'submitted':
        statusEnum = ApplicationStatus.submitted;
        break;
      case 'under_review':
        statusEnum = ApplicationStatus.underReview;
        break;
      case 'accepted':
        statusEnum = ApplicationStatus.accepted;
        break;
      case 'rejected':
        statusEnum = ApplicationStatus.failed;
        break;
      default:
        statusEnum = ApplicationStatus.submitted;
    }
    return ApplicationItem(
      id: json['id'] ?? '',
      referenceNumber: json['application_reference'] ?? '',
      jobId: json['job_id'] ?? '',
      jobTitle: json['job_title'] ?? '',
      location: json['job_location'] ?? '',
      appliedDate: json['applied_at'] != null
          ? DateTime.parse(json['applied_at']).toLocal().toString().split(' ')[0]
          : 'Today',
      status: statusEnum,
    );
  }
}