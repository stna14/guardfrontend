enum DocumentStatus {
  verified,
  pendingReview,
  requiredLater,
  uploaded,
}

class UserDocument {
  final String id;
  final String title;
  String fileName;
  final String details;
  DocumentStatus status;

  UserDocument({
    required this.id,
    required this.title,
    required this.fileName,
    required this.details,
    required this.status,
  });

  String get statusBadgeText {
    switch (status) {
      case DocumentStatus.verified:
        return 'Verified';
      case DocumentStatus.pendingReview:
        return 'Pending Review';
      case DocumentStatus.requiredLater:
        return 'Required Later';
      case DocumentStatus.uploaded:
        return 'Uploaded';
    }
  }
}
