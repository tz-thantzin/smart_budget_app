import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:budget_app/core/extensions/build_context_extensions.dart';
import 'package:budget_app/core/shared_widgets/app_panel.dart';
import 'package:budget_app/core/shared_widgets/app_scaffold.dart';
import 'package:budget_app/core/shared_widgets/app_state_views.dart';
import 'package:budget_app/domain/entities/category_entity.dart';
import 'package:budget_app/domain/entities/enums.dart';
import 'package:budget_app/presentation/viewmodels/category_viewmodel.dart';
import 'package:budget_app/presentation/viewmodels/transaction_viewmodel.dart';
import 'package:budget_app/presentation/widgets/category_avatar.dart';
import 'package:budget_app/router/app_routes.dart';

class CategoriesManagementScreen extends ConsumerWidget {
  const CategoriesManagementScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.localization;
    return AppScaffold(
      title: l10n.categories,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(AppRoutes.addEditCategory),
        icon: const Icon(Icons.add_rounded),
        label: Text(l10n.addCategory),
      ),
      child: ref
          .watch(categoryViewModelProvider)
          .when(
            data: (categories) => categories.isEmpty
                ? AppEmptyView(
                    icon: Icons.category_outlined,
                    message: l10n.categoriesWillAppearHere,
                  )
                : ListView(
                    padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 96.h),
                    children: [
                      _CategoryGroup(
                        title: l10n.expense,
                        categories: categoriesForType(
                          categories,
                          TransactionType.expense,
                        ),
                      ),
                      _CategoryGroup(
                        title: l10n.income,
                        categories: categoriesForType(
                          categories,
                          TransactionType.income,
                        ),
                      ),
                    ],
                  ),
            error: (_, _) => AppErrorView(
              onRetry: () => ref.invalidate(categoryViewModelProvider),
            ),
            loading: () => const AppLoadingView(),
          ),
    );
  }
}

class _CategoryGroup extends StatelessWidget {
  const _CategoryGroup({required this.title, required this.categories});

  final String title;
  final List<CategoryEntity> categories;

  @override
  Widget build(BuildContext context) {
    if (categories.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.only(bottom: 20.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          SizedBox(height: 8.h),
          AppPanel(
            padding: EdgeInsets.zero,
            children: [
              for (final category in categories)
                ListTile(
                  onTap: () =>
                      context.push(AppRoutes.addEditCategory, extra: category),
                  leading: CategoryAvatar(category: category),
                  title: Text(category.name),
                  trailing: const Icon(Icons.chevron_right_rounded),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class AddEditCategoryScreen extends ConsumerStatefulWidget {
  const AddEditCategoryScreen({super.key, this.category});

  final CategoryEntity? category;

  @override
  ConsumerState<AddEditCategoryScreen> createState() =>
      _AddEditCategoryScreenState();
}

class _AddEditCategoryScreenState extends ConsumerState<AddEditCategoryScreen> {
  late final TextEditingController _name;
  late TransactionType _type;
  late int _iconCodePoint;
  late int _colorHex;
  bool _showNameError = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final category = widget.category;
    _name = TextEditingController(text: category?.name);
    _type = category?.type ?? TransactionType.expense;
    _iconCodePoint = category == null
        ? categoryIcons.first.codePoint
        : categoryIconFromCodePoint(category.iconCodePoint).codePoint;
    _colorHex = category?.colorHex ?? categoryColors.first;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.localization;
    final category = widget.category;
    final textTheme = Theme.of(context).textTheme;
    return AppScaffold(
      title: category == null ? l10n.addCategory : l10n.editCategory,
      actions: [
        if (category != null)
          IconButton(
            tooltip: l10n.delete,
            onPressed: () => _deleteCategory(category.id),
            icon: const Icon(Icons.delete_outline_rounded),
          ),
      ],
      bottomAction: FilledButton(
        onPressed: _isSaving ? null : _save,
        child: Text(l10n.saveCategory),
      ),
      child: ListView(
        padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 16.h),
        children: [
          SegmentedButton<TransactionType>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(
                value: TransactionType.expense,
                label: Text(l10n.expense),
              ),
              ButtonSegment(
                value: TransactionType.income,
                label: Text(l10n.income),
              ),
            ],
            selected: {_type},
            onSelectionChanged: (selection) =>
                setState(() => _type = selection.first),
          ),
          SizedBox(height: 20.h),
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) {
              if (_showNameError) setState(() => _showNameError = false);
            },
            decoration: InputDecoration(
              labelText: l10n.categoryName,
              errorText: _showNameError ? l10n.enterCategoryName : null,
              prefixIcon: Icon(
                categoryIconFromCodePoint(_iconCodePoint),
                color: Color(_colorHex),
              ),
            ),
          ),
          SizedBox(height: 20.h),
          Text(l10n.color, style: textTheme.labelLarge),
          SizedBox(height: 10.h),
          Wrap(
            spacing: 10.w,
            runSpacing: 10.h,
            children: [
              for (final color in {_colorHex, ...categoryColors})
                _PickerOption(
                  selected: color == _colorHex,
                  color: Color(color),
                  icon: color == _colorHex ? Icons.check_rounded : null,
                  filled: true,
                  onTap: () => setState(() => _colorHex = color),
                ),
            ],
          ),
          SizedBox(height: 20.h),
          Text(l10n.icon, style: textTheme.labelLarge),
          SizedBox(height: 10.h),
          Wrap(
            spacing: 10.w,
            runSpacing: 10.h,
            children: [
              for (final icon in categoryIcons)
                _PickerOption(
                  selected: icon.codePoint == _iconCodePoint,
                  color: Color(_colorHex),
                  icon: icon,
                  onTap: () => setState(() => _iconCodePoint = icon.codePoint),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _showNameError = true);
      return;
    }

    setState(() => _isSaving = true);
    try {
      final viewModel = ref.read(categoryViewModelProvider.notifier);
      final category = widget.category;
      if (category == null) {
        await viewModel.addCategory(name, _type, _iconCodePoint, _colorHex);
      } else {
        await viewModel.updateCategory(
          CategoryEntity(
            id: category.id,
            name: name,
            type: _type,
            iconCodePoint: _iconCodePoint,
            colorHex: _colorHex,
          ),
        );
      }
      if (!mounted) return;
      context.pop(true);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _deleteCategory(String id) async {
    final l10n = context.localization;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.deleteCategoryQuestion),
        content: Text(l10n.deleteCategoryMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    await ref.read(categoryViewModelProvider.notifier).deleteCategory(id);
    if (!mounted) return;
    context.pop(true);
  }
}

class _PickerOption extends StatelessWidget {
  const _PickerOption({
    required this.selected,
    required this.color,
    required this.onTap,
    this.icon,
    this.filled = false,
  });

  final bool selected;
  final Color color;
  final VoidCallback onTap;
  final IconData? icon;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isSolid = filled || selected;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: isSolid ? color : colorScheme.surfaceContainerHighest,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox.square(
            dimension: 48.r,
            child: icon == null
                ? null
                : Icon(
                    icon,
                    color: isSolid
                        ? Colors.white
                        : colorScheme.onSurfaceVariant,
                  ),
          ),
        ),
      ),
    );
  }
}
