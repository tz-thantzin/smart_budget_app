import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:budget_app/core/utils/id_generator.dart';
import 'package:budget_app/di/app_providers.dart';
import 'package:budget_app/domain/entities/category_entity.dart';
import 'package:budget_app/domain/entities/enums.dart';
import 'package:budget_app/presentation/viewmodels/dashboard_viewmodel.dart';
import 'package:budget_app/presentation/viewmodels/reports_viewmodel.dart';

const categoryIcons = [
  Icons.category_rounded,
  Icons.restaurant_rounded,
  Icons.shopping_basket_rounded,
  Icons.directions_bus_rounded,
  Icons.home_rounded,
  Icons.bolt_rounded,
  Icons.phone_android_rounded,
  Icons.family_restroom_rounded,
  Icons.send_rounded,
  Icons.medical_services_rounded,
  Icons.school_rounded,
  Icons.shopping_bag_rounded,
  Icons.movie_rounded,
  Icons.flight_rounded,
  Icons.volunteer_activism_rounded,
  Icons.payments_rounded,
  Icons.work_rounded,
];

const categoryColors = [
  0xFF009688,
  0xFFFF9800,
  0xFFD84343,
  0xFFC2407A,
  0xFF7A4FB5,
  0xFF3F63C4,
  0xFF1E88C9,
  0xFF4C8C3B,
  0xFF8D6E4A,
  0xFF5F6F7A,
];

final categoryViewModelProvider =
    AsyncNotifierProvider<CategoryViewModel, List<CategoryEntity>>(
      CategoryViewModel.new,
    );

final categoryListProvider = Provider<List<CategoryEntity>>(
  (ref) => ref.watch(categoryViewModelProvider).value ?? const [],
);

class CategoryViewModel extends AsyncNotifier<List<CategoryEntity>> {
  @override
  Future<List<CategoryEntity>> build() async {
    return ref.read(getCategoriesUseCaseProvider).call();
  }

  Future<void> addCategory(
    String name,
    TransactionType type,
    int icon,
    int color,
  ) async {
    final category = CategoryEntity(
      id: newId(),
      name: name,
      type: type,
      iconCodePoint: icon,
      colorHex: color,
    );
    await ref.read(addCategoryUseCaseProvider).call(category);
    await _refresh();
  }

  Future<void> updateCategory(CategoryEntity category) async {
    await ref.read(updateCategoryUseCaseProvider).call(category);
    await _refresh();
  }

  Future<void> deleteCategory(String id) async {
    await ref.read(deleteCategoryUseCaseProvider).call(id);
    await _refresh();
  }

  Future<void> _refresh() async {
    state = AsyncData(await ref.read(getCategoriesUseCaseProvider).call());
    ref.invalidate(dashboardViewModelProvider);
    ref.invalidate(reportsViewModelProvider);
  }
}

CategoryEntity? findCategoryById(List<CategoryEntity> categories, String? id) =>
    categories.firstWhereOrNull((c) => c.id == id);

IconData categoryIconFromCodePoint(int codePoint) =>
    categoryIcons.firstWhereOrNull((icon) => icon.codePoint == codePoint) ??
    Icons.category_rounded;
