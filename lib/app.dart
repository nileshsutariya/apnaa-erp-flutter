import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/config/app_config.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/login_screen.dart';
import 'features/auth/onboarding_company_screen.dart';
import 'features/shell/app_shell.dart';
import 'providers/auth_provider.dart';

class ApnaaErpApp extends ConsumerWidget {
  const ApnaaErpApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);

    Widget home;
    if (auth.loading) {
      home = const _SplashScreen();
    } else if (!auth.isAuthenticated) {
      home = const LoginScreen();
    } else if (auth.companies.isEmpty && !auth.isPlatformAdmin) {
      home = const OnboardingCompanyScreen();
    } else {
      home = AppShell(key: ValueKey('shell-${auth.workspaceKey}'));
    }

    return MaterialApp(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: home,
    );
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 14),
            Text(
              'Loading Apnaa ERP…',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}
