import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:budget_app/core/extensions/build_context_extensions.dart';
import 'package:budget_app/core/theme/app_theme.dart';
import 'package:budget_app/domain/entities/category_entity.dart';
import 'package:budget_app/presentation/viewmodels/category_viewmodel.dart';
import 'package:budget_app/router/app_routes.dart';

class CategoryChips extends StatelessWidget {
  const CategoryChips({
    required this.categories,
    required this.selectedId,
    required this.onSelected,
    this.noneLabel,
    super.key,
  });

  final List<CategoryEntity> categories;
  final String? selectedId;
  final ValueChanged<String?> onSelected;
  final String? noneLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.localization;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.categoryOptional, style: theme.textTheme.labelLarge),
        SizedBox(height: 6.h),
        Wrap(
          spacing: 8.w,
          children: [
            ChoiceChip(
              label: Text(noneLabel ?? l10n.noCategory),
              selected: findCategoryById(categories, selectedId) == null,
              showCheckmark: false,
              onSelected: (_) => onSelected(null),
            ),
            for (final category in categories)
              ChoiceChip(
                avatar: Icon(
                  categoryIconFromCodePoint(category.iconCodePoint),
                  color: theme.colorScheme.onSurfaceTint(
                    Color(category.colorHex),
                  ),
                ),
                label: Text(category.name),
                selected: category.id == selectedId,
                showCheckmark: false,
                onSelected: (_) => onSelected(category.id),
              ),
            ActionChip(
              avatar: const Icon(Icons.add_rounded),
              label: Text(l10n.addCategory),
              onPressed: () => context.push(AppRoutes.addEditCategory),
            ),
          ],
        ),
      ],
    );
  }
}
