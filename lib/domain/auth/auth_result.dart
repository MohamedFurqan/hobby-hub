sealed class AuthResult {
  const AuthResult();
}

/// Successful authentication operation.
class AuthSuccess extends AuthResult {
  final String? userId;
  const AuthSuccess({this.userId});
}

/// Failed authentication operation with user-friendly message.
class AuthFailure extends AuthResult {
  final String message;
  const AuthFailure(this.message);
}
