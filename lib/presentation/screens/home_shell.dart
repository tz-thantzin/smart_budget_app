import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:budget_app/core/extensions/build_context_extensions.dart';
import 'package:budget_app/presentation/viewmodels/budget_viewmodel.dart';
import 'package:budget_app/presentation/viewmodels/dashboard_viewmodel.dart';
import 'package:budget_app/presentation/viewmodels/reports_viewmodel.dart';

class HomeShell extends HookConsumerWidget {
  const HomeShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.localization;
    final loadedOn = useRef(DateUtils.dateOnly(DateTime.now()));

    useOnAppLifecycleStateChange((_, state) {
      final today = DateUtils.dateOnly(DateTime.now());
      if (state != AppLifecycleState.resumed || today == loadedOn.value) return;
      loadedOn.value = today;
      ref
        ..invalidate(budgetViewModelProvider)
        ..invalidate(dashboardViewModelProvider)
        ..invalidate(reportsViewModelProvider);
    });

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (index) => navigationShell.goBranch(
          index,
          initialLocation: index == navigationShell.currentIndex,
        ),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.account_balance_wallet_outlined),
            selectedIcon: const Icon(Icons.account_balance_wallet_rounded),
            label: l10n.home,
          ),
          NavigationDestination(
            icon: const Icon(Icons.receipt_long_outlined),
            selectedIcon: const Icon(Icons.receipt_long_rounded),
            label: l10n.history,
          ),
          NavigationDestination(
            icon: const Icon(Icons.savings_outlined),
            selectedIcon: const Icon(Icons.savings_rounded),
            label: l10n.budgets,
          ),
          NavigationDestination(
            icon: const Icon(Icons.bar_chart_outlined),
            selectedIcon: const Icon(Icons.bar_chart_rounded),
            label: l10n.reports,
          ),
        ],
      ),
    );
  }
}
