import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/networking/api_client.dart';
import 'core/routing/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/application/auth_controller.dart';
import 'features/auth/data/auth_service.dart';
import 'features/auth/data/auth_session_store.dart';

void main() {
  final sessionStore = AuthSessionStore();
  late final AuthController authController;
  final apiClient = ApiClient(
    accessTokenProvider: () async => sessionStore.accessToken,
    onUnauthorized: () => authController.handleUnauthorized(),
  );
  authController = AuthController(
    authService: AuthService(
      apiClient: apiClient,
      sessionStore: sessionStore,
    ),
    sessionStore: sessionStore,
  );
  final router = createAppRouter(
    authController: authController,
    apiClient: apiClient,
  );
  unawaited(authController.restoreSession());

  runApp(
    ProviderScope(
      child: ApotekDesktopApp(router: router),
    ),
  );
}

class ApotekDesktopApp extends StatelessWidget {
  const ApotekDesktopApp({required this.router, super.key});

  final GoRouter router;

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Apotek Arrahmanfarma',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.light,
      routerConfig: router,
    );
  }
}
