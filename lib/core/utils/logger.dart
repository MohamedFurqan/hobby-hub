import 'package:flutter/foundation.dart';

class Logger {
  static void info(String message) => debugPrint('[INFO] $message');
  static void error(String message, [Object? error]) =>
      debugPrint('[ERROR] $message ${error != null ? '| $error' : ''}');
}
