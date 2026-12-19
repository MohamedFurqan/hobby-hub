import 'package:hobby_hub/domain/resource/resource_model.dart';

/// Result type for resource repository operations.
sealed class ResourceResult {
  const ResourceResult();
}

class ResourceSuccess extends ResourceResult {
  final ResourceModel? resource;
  const ResourceSuccess({this.resource});
}

class ResourceFailure extends ResourceResult {
  final String message;
  const ResourceFailure(this.message);
}
