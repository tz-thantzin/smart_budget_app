import 'package:material_ui/material_ui.dart';

import 'package:budget_app/core/theme/app_theme.dart';
import 'package:budget_app/domain/entities/category_entity.dart';
import 'package:budget_app/presentation/viewmodels/category_viewmodel.dart';

class CategoryAvatar extends StatelessWidget {
  const CategoryAvatar({
    required this.category,
    this.fallbackIcon = Icons.label_off_outlined,
    super.key,
  });

  final CategoryEntity? category;
  final IconData fallbackIcon;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final category = this.category;
    final color = category == null
        ? colorScheme.onSurfaceVariant
        : colorScheme.onSurfaceTint(Color(category.colorHex));
    return CircleAvatar(
      backgroundColor: color.withValues(alpha: 0.14),
      child: Icon(
        category == null
            ? fallbackIcon
            : categoryIconFromCodePoint(category.iconCodePoint),
        color: color,
      ),
    );
  }
}
