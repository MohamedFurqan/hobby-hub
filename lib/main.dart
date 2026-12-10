import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:hobby_hub/core/constants/app_constants.dart';
import 'package:hobby_hub/core/theme/app_theme.dart';
import 'package:hobby_hub/firebase_options.dart'; // Auto-generated

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase before app starts
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  runApp(const ProviderScope(child: HobbyHubApp()));
}

class HobbyHubApp extends ConsumerWidget {
  const HobbyHubApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Future: Replace with GoRouter integration from Module 09
    // For now, simple placeholder to validate Riverpod works
    return MaterialApp(
      title: AppConstants.appName,
      theme: AppTheme.lightTheme, // Will be created in Task 6
      darkTheme: AppTheme.darkTheme, // Will be created in Task 6
      themeMode: ThemeMode.system,
      home: const Scaffold(
        body: Center(child: Text('HobbyHub Foundation Ready')),
      ),
    );
  }
}
