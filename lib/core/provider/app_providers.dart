import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'app_providers.g.dart';

/// Health check provider to validate Riverpod configuration.
/// Remove or replace with real providers in future modules.
@riverpod
String appHealthCheck(AppHealthCheckRef ref) {
  return 'Riverpod configured successfully';
}
