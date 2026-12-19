import 'package:go_router/go_router.dart';
import '../../core/networking/api_client.dart';
import '../../features/auth/application/auth_controller.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/app_shell/app_shell.dart';
import '../../features/dashboard/dashboard_screen.dart';
import '../../features/products/presentation/product_page.dart';
import '../../features/purchases/presentation/purchase_page.dart';
import '../../features/sales/presentation/pos_page.dart';
import '../../features/sales/presentation/sales_history_page.dart';
import '../../features/sales/presentation/sales_report_page.dart';
import '../../features/audit_logs/presentation/audit_logs_page.dart';
import '../../features/batches/presentation/batches_page.dart';
import '../../features/settings/presentation/settings_page.dart';
import '../../features/users/presentation/users_page.dart';
import '../../features/inventory/presentation/inventory_page.dart';
import '../../features/placeholder/placeholder_page.dart';
import '../../features/categories/presentation/category_page.dart';
import '../../features/suppliers/presentation/supplier_page.dart';
import '../../features/units/presentation/unit_page.dart';
import '../../features/splash/splash_screen.dart';
import 'navigation_config.dart';

GoRouter createAppRouter({
  String initialLocation = '/splash',
  required AuthController authController,
  required ApiClient apiClient,
}) {
  return GoRouter(
    initialLocation: initialLocation,
    refreshListenable: authController,
    redirect: (context, state) {
      final path = state.uri.path;
      if (!authController.isRestored) {
        return path == '/splash' ? null : '/splash';
      }
      if (authController.isAuthenticated) {
        return path == '/login' || path == '/splash' ? '/dashboard' : null;
      }
      return path == '/login' ? null : '/login';
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) =>
            LoginScreen(authController: authController),
      ),
      ShellRoute(
        builder: (context, state, child) => AppShell(
          path: state.uri.path,
          user: authController.user!,
          onLogout: authController.logout,
          child: child,
        ),
        routes: [
          for (final entry in flattenAppNavigation())
            GoRoute(
              path: entry.path!,
              builder: (context, state) {
                if (entry.path == dashboardNavigation.path) {
                  final user = authController.user;
                  return DashboardScreen(
                    apiClient: apiClient,
                    canViewReports: user?.role == 'OWNER',
                    userFullName: user?.fullName,
                  );
                }
                if (entry.path == '/master-data/categories') {
                  return CategoryPage(apiClient: apiClient);
                }
                if (entry.path == '/master-data/units') {
                  return UnitPage(apiClient: apiClient);
                }
                if (entry.path == '/master-data/suppliers') {
                  return SupplierPage(apiClient: apiClient);
                }
                if (entry.path == '/master-data/products') {
                  return ProductPage(apiClient: apiClient);
                }
                if (entry.path == '/inventory/stock' ||
                    entry.path == '/inventory/stock-opname') {
                  final role = authController.user?.role;
                  final canMutateStock =
                      role == 'OWNER' || role == 'MANAJEMEN_BARANG';
                  return InventoryPage(
                    apiClient: apiClient,
                    canMutateStock: canMutateStock,
                  );
                }
                if (entry.path == '/inventory/batches') {
                  final role = authController.user?.role;
                  return BatchesPage(
                    apiClient: apiClient,
                    canManage: role == 'OWNER' || role == 'MANAJEMEN_BARANG',
                  );
                }
                if (entry.path == '/purchases/new' ||
                    entry.path == '/purchases/history') {
                  final role = authController.user?.role;
                  final canManage =
                      role == 'OWNER' || role == 'MANAJEMEN_BARANG';
                  return PurchasePage(
                    apiClient: apiClient,
                    canManage: canManage,
                    initialCreate: entry.path == '/purchases/new',
                  );
                }
                if (entry.path == '/sales/pos') {
                  final role = authController.user?.role;
                  final canUsePos = role == 'OWNER' || role == 'PEGAWAI';
                  return PosPage(
                    apiClient: apiClient,
                    canUsePos: canUsePos,
                  );
                }
                if (entry.path == '/sales/transactions') {
                  return SalesHistoryPage(
                    apiClient: apiClient,
                    canVoid: authController.user?.role == 'OWNER',
                  );
                }
                if (entry.path == '/reports') {
                  final canViewReports = authController.user?.role == 'OWNER';
                  return SalesReportPage(
                    apiClient: apiClient,
                    canViewReports: canViewReports,
                  );
                }
                if (entry.path == '/users') {
                  final user = authController.user;
                  return UsersPage(
                    apiClient: apiClient,
                    currentUserId: user?.id ?? '',
                    canManage: user?.role == 'OWNER',
                  );
                }
                if (entry.path == '/audit-logs') {
                  return AuditLogsPage(
                    apiClient: apiClient,
                    canView: authController.user?.role == 'OWNER',
                  );
                }
                if (entry.path == '/settings') {
                  final canEdit = authController.user?.role == 'OWNER';
                  return SettingsPage(
                    apiClient: apiClient,
                    canEdit: canEdit,
                  );
                }
                return PlaceholderPage(
                  title: entry.label,
                  icon: entry.icon,
                  description: entry.description!,
                );
              },
            ),
        ],
      ),
    ],
  );
}
