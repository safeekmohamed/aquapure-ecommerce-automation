import 'notification_service.dart';

/// Result of dispatching EmailJS email, TextBee SMS, and Push order alerts.
typedef WebhookDispatchResult = NotificationDispatchResult;

/// Backward-compatible wrapper delegating to [NotificationService].
class WebhookService extends NotificationService {
  WebhookService({super.client});
}
