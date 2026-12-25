import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:budget_app/core/extensions/build_context_extensions.dart';
import 'package:budget_app/router/app_routes.dart';

class AddTransactionButton extends StatelessWidget {
  const AddTransactionButton({super.key});

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton.extended(
      heroTag: null,
      onPressed: () => context.push(AppRoutes.addTransaction),
      icon: const Icon(Icons.add_rounded),
      label: Text(context.localization.add),
    );
  }
}
