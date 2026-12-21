import 'package:flutter/material.dart';

import 'core/config/api_config.dart';
import 'core/network/api_client.dart';
import 'core/storage/owner_session_store.dart';
import 'features/auth/data/auth_repository.dart';
import 'features/auth/presentation/auth_controller.dart';
import 'features/auth/presentation/login_screen.dart';
import 'features/monitoring/data/monitoring_repository.dart';
import 'features/monitoring/presentation/owner_shell.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final sessions = SecureOwnerSessionStore();
  final api = ApiClient(
    baseUrl: ApiConfig.baseUrl,
    accessTokenProvider: () async => (await sessions.read())?.accessToken,
  );
  final auth = OwnerAuthController(
    AuthRepository(api: api, sessions: sessions),
  );
  api.onUnauthorized = auth.expireSession;
  runApp(ApotekOwnerApp(auth: auth, monitoring: MonitoringRepository(api)));
}

class ApotekOwnerApp extends StatefulWidget {
  const ApotekOwnerApp({
    required this.auth,
    required this.monitoring,
    super.key,
  });

  final OwnerAuthController auth;
  final OwnerMonitoringGateway monitoring;

  @override
  State<ApotekOwnerApp> createState() => _ApotekOwnerAppState();
}

class _ApotekOwnerAppState extends State<ApotekOwnerApp> {
  @override
  void initState() {
    super.initState();
    widget.auth.addListener(_refresh);
    widget.auth.initialize();
  }

  @override
  void didUpdateWidget(covariant ApotekOwnerApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.auth != widget.auth) {
      oldWidget.auth.removeListener(_refresh);
      widget.auth.addListener(_refresh);
    }
  }

  @override
  void dispose() {
    widget.auth.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Apotek Arrahmanfarma',
      debugShowCheckedModeBanner: false,
      theme: _buildTheme(),
      home: switch (widget.auth.status) {
        OwnerAuthStatus.initializing => const _StartupScreen(),
        OwnerAuthStatus.signedOut => LoginScreen(auth: widget.auth),
        OwnerAuthStatus.signedIn => OwnerShell(
            auth: widget.auth,
            monitoring: widget.monitoring,
          ),
      },
    );
  }

  ThemeData _buildTheme() {
    const primary = Color(0xFF0E56C6);
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        primary: primary,
        secondary: const Color(0xFF10B981),
        surface: Colors.white,
      ),
      scaffoldBackgroundColor: const Color(0xFFF3F6FC),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: Color(0xFFEBF0F7),
        thickness: 1,
        space: 1,
      ),
    );
  }
}

class _StartupScreen extends StatelessWidget {
  const _StartupScreen();

  @override
  Widget build(BuildContext context) => const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
}
