import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme/app_theme.dart';
import 'features/editor/presentation/dashboard_screen.dart';
import 'features/auth/presentation/login_screen.dart';
import 'features/auth/application/auth_controller.dart';
import 'core/services/persistence_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  final persistenceService = PersistenceService();
  await persistenceService.init();
  
  runApp(const ProviderScope(child: PixelGuardApp()));
}

class PixelGuardApp extends ConsumerWidget {
  const PixelGuardApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authControllerProvider);

    return MaterialApp(
      title: 'PixelGuard Editor',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: authState.isAuthenticated ? const DashboardScreen() : const LoginScreen(),
    );
  }
}
