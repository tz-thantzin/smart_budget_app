import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:budget_app/domain/entities/budget_entity.dart';
import 'package:budget_app/domain/entities/category_entity.dart';
import 'package:budget_app/domain/entities/transaction_entity.dart';
import 'package:budget_app/presentation/screens/budget_screens.dart';
import 'package:budget_app/presentation/screens/category_screens.dart';
import 'package:budget_app/presentation/screens/dashboard_screen.dart';
import 'package:budget_app/presentation/screens/home_shell.dart';
import 'package:budget_app/presentation/screens/login_screen.dart';
import 'package:budget_app/presentation/screens/reports_analytics_screen.dart';
import 'package:budget_app/presentation/screens/settings_screen.dart';
import 'package:budget_app/presentation/screens/splash_screen.dart';
import 'package:budget_app/presentation/screens/transaction_screens.dart';
import 'package:budget_app/router/app_routes.dart';

final rootNavigatorKey = GlobalKey<NavigatorState>();

GoRouter buildAppRouter() {
  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: AppRoutes.splash,
    routes: [
      GoRoute(path: AppRoutes.splash, builder: (_, _) => const SplashScreen()),
      GoRoute(path: AppRoutes.login, builder: (_, _) => const LoginScreen()),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => HomeShell(navigationShell: shell),
        branches: [
          _tab(AppRoutes.dashboard, const DashboardScreen()),
          _tab(AppRoutes.transactionHistory, const TransactionHistoryScreen()),
          _tab(AppRoutes.budgets, const BudgetListScreen()),
          _tab(AppRoutes.reports, const ReportsAnalyticsScreen()),
        ],
      ),
      GoRoute(
        path: AppRoutes.addTransaction,
        builder: (_, _) => const AddTransactionScreen(),
      ),
      GoRoute(
        path: AppRoutes.editTransaction,
        builder: (_, state) => EditTransactionScreen(
          transaction: state.extra! as TransactionEntity,
        ),
      ),
      GoRoute(
        path: AppRoutes.transactionDetail,
        builder: (_, state) => TransactionDetailScreen(
          transaction: state.extra! as TransactionEntity,
        ),
      ),
      GoRoute(
        path: AppRoutes.categories,
        builder: (_, _) => const CategoriesManagementScreen(),
      ),
      GoRoute(
        path: AppRoutes.addEditCategory,
        builder: (_, state) =>
            AddEditCategoryScreen(category: state.extra as CategoryEntity?),
      ),
      GoRoute(
        path: AppRoutes.addEditBudget,
        builder: (_, state) =>
            CreateEditBudgetScreen(budget: state.extra as BudgetEntity?),
      ),
      GoRoute(
        path: AppRoutes.budgetDetail,
        builder: (_, state) =>
            BudgetDetailScreen(budget: state.extra! as BudgetEntity),
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (_, _) => const SettingsScreen(),
      ),
    ],
  );
}

StatefulShellBranch _tab(String path, Widget screen) {
  return StatefulShellBranch(
    routes: [GoRoute(path: path, builder: (_, _) => screen)],
  );
}
