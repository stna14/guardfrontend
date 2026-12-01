enum NotificationType {
  applicationUpdate,
  documentVerified,
  jobMatch,
  paymentConfirmed,
}

class NotificationItem {
  final String id;
  final String title;
  final String description;
  final String timestamp;
  bool isUnread;
  final NotificationType type;

  NotificationItem({
    required this.id,
    required this.title,
    required this.description,
    required this.timestamp,
    this.isUnread = true,
    required this.type,
  });
}
