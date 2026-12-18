import 'package:hobby_hub/domain/session/session_model.dart';

/// Represents the outcome of a session operation.
sealed class SessionResult {
  const SessionResult();
}

/// Successful session operation with optional session data.
class SessionSuccess extends SessionResult {
  final SessionModel? session;
  final List<SessionModel>? sessions; // For list operations
  const SessionSuccess({this.session, this.sessions});
}

/// Failed session operation with user-friendly message.
class SessionFailure extends SessionResult {
  final String message;
  const SessionFailure(this.message);
}
