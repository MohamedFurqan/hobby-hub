import 'package:hobby_hub/domain/user/user_model.dart';

/// Represents the outcome of a profile operation.
sealed class ProfileResult {
  const ProfileResult();
}

/// Successful profile operation with optional user data.
class ProfileSuccess extends ProfileResult {
  final UserModel? user;
  const ProfileSuccess({this.user});
}

/// Failed profile operation with user-friendly message.
class ProfileFailure extends ProfileResult {
  final String message;
  const ProfileFailure(this.message);
}
