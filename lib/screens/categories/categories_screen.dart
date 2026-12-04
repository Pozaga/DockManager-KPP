import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../blocs/category/category_bloc.dart';
import '../../blocs/category/category_event.dart';
import '../../blocs/category/category_state.dart';
import '../../blocs/document/document_bloc.dart';
import '../../blocs/document/document_state.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/custom_button.dart';
import '../../core/widgets/custom_text_field.dart';
import '../../models/category_model.dart';

/// Екран керування категоріями документів (FR8, Рис. 8 макетів).
class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  final TextEditingController _newCategoryController = TextEditingController();
  Color _selectedColor = AppColors.categoryMedical;

  final List<Color> _availableColors = const [
    AppColors.categoryPersonal,
    AppColors.categoryTransport,
    AppColors.categoryFinance,
    AppColors.categoryEducation,
    AppColors.categoryHousing,
    AppColors.categoryMedical,
    Color(0xFF10B981),
    Color(0xFF6366F1),
  ];

  @override
  void dispose() {
    _newCategoryController.dispose();
    super.dispose();
  }

  void _handleAddCategory() {
    final name = _newCategoryController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Вкажіть назву категорії!')),
      );
      return;
    }

    context.read<CategoryBloc>().add(
          AddCategoryEvent(
            name: name,
            color: _selectedColor,
          ),
        );
    _newCategoryController.clear();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Категорію «$name» успішно створено!'),
        backgroundColor: AppColors.statusActive,
      ),
    );
  }

  void _handleEditCategory(CategoryModel cat) {
    final editController = TextEditingController(text: cat.name);
    Color editColor = cat.color;

    showDialog(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Редагувати категорію'),
              content: SizedBox(
                width: 380,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CustomTextField(
                      label: 'Назва категорії',
                      controller: editController,
                      prefixIcon: Icons.label_outline,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Колір позначки',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: _availableColors.map((color) {
                        final isSelected =
                            editColor.toARGB32() == color.toARGB32();
                        return InkWell(
                          onTap: () {
                            setDialogState(() {
                              editColor = color;
                            });
                          },
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isSelected
                                    ? Colors.white
                                    : Colors.transparent,
                                width: 2.5,
                              ),
                            ),
                            child: isSelected
                                ? const Icon(Icons.check,
                                    color: Colors.white, size: 18)
                                : null,
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogCtx).pop(),
                  child: const Text('Скасувати'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary),
                  onPressed: () {
                    final newName = editController.text.trim();
                    if (newName.isEmpty) return;
                    this.context.read<CategoryBloc>().add(
                          UpdateCategoryEvent(
                            categoryId: cat.categoryId,
                            name: newName,
                            color: editColor,
                          ),
                        );
                    Navigator.of(dialogCtx).pop();
                  },
                  child: const Text('Зберегти',
                      style: TextStyle(color: Colors.white)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _handleDeleteCategory(CategoryModel cat, int docCount) {
    context
        .read<CategoryBloc>()
        .add(DeleteCategoryEvent(cat, actualDocumentCount: docCount));
  }

  String _pluralDocs(int count) {
    if (count % 10 == 1 && count % 100 != 11) return 'документ';
    if (count % 10 >= 2 &&
        count % 10 <= 4 &&
        (count % 100 < 10 || count % 100 >= 20)) {
      return 'документи';
    }
    return 'документів';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final size = MediaQuery.of(context).size;
    final isDesktop = size.width >= 860;

    final docState = context.watch<DocumentBloc>().state;
    final allDocs =
        docState is DocumentLoaded ? docState.allDocuments : const [];

    return BlocConsumer<CategoryBloc, CategoryState>(
      listener: (context, state) {
        if (state is CategoryError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: AppColors.statusExpired,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      },
      builder: (context, state) {
        final categories =
            state is CategoryLoaded ? state.categories : <CategoryModel>[];

        Widget listCard = Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark ? AppColors.borderDark : AppColors.borderLight,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Наявні категорії (${categories.length})',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isDark
                      ? AppColors.textPrimaryDark
                      : AppColors.textPrimaryLight,
                ),
              ),
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 8),
              if (state is CategoryLoading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator(),
                  ),
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: categories.length,
                  separatorBuilder: (context, index) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final cat = categories[index];
                    final docCount = allDocs
                        .where((d) =>
                            d.categoryId == cat.categoryId ||
                            d.categoryName == cat.name)
                        .length;
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Row(
                        children: [
                          Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              color: cat.color,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Text(
                              cat.name,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: isDark
                                    ? AppColors.textPrimaryDark
                                    : AppColors.textPrimaryLight,
                              ),
                            ),
                          ),
                          Text(
                            '$docCount ${_pluralDocs(docCount)}',
                            style: TextStyle(
                              fontSize: 13,
                              color: isDark
                                  ? AppColors.textSecondaryDark
                                  : AppColors.textSecondaryLight,
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            icon: const Icon(Icons.edit_outlined, size: 19),
                            tooltip: 'Редагувати категорію',
                            onPressed: () => _handleEditCategory(cat),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline, size: 20),
                            color: docCount > 0
                                ? AppColors.textMutedLight
                                : Colors.red,
                            tooltip: docCount > 0
                                ? 'Неможливо видалити (містить документи)'
                                : 'Видалити категорію',
                            onPressed: () =>
                                _handleDeleteCategory(cat, docCount),
                          ),
                        ],
                      ),
                    );
                  },
                ),
            ],
          ),
        );

        Widget createCard = Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark ? AppColors.borderDark : AppColors.borderLight,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Нова категорія',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isDark
                      ? AppColors.textPrimaryDark
                      : AppColors.textPrimaryLight,
                ),
              ),
              const SizedBox(height: 20),
              CustomTextField(
                label: 'Назва категорії',
                controller: _newCategoryController,
                hintText: 'Наприклад: Медичні',
                prefixIcon: Icons.label_outline,
              ),
              const SizedBox(height: 20),
              Text(
                'Колір позначки',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: isDark
                      ? AppColors.textSecondaryDark
                      : AppColors.textSecondaryLight,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: _availableColors.map((color) {
                  final isSelected = _selectedColor == color;
                  return InkWell(
                    onTap: () {
                      setState(() {
                        _selectedColor = color;
                      });
                    },
                    borderRadius: BorderRadius.circular(24),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSelected ? Colors.white : Colors.transparent,
                          width: 3,
                        ),
                        boxShadow: isSelected
                            ? [
                                BoxShadow(
                                  color: color.withValues(alpha: 0.6),
                                  blurRadius: 8,
                                  spreadRadius: 2,
                                )
                              ]
                            : null,
                      ),
                      child: isSelected
                          ? const Icon(Icons.check,
                              color: Colors.white, size: 20)
                          : null,
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 28),
              CustomButton(
                text: 'Додати категорію',
                icon: Icons.add,
                variant: ButtonVariant.primary,
                height: 44,
                onPressed: _handleAddCategory,
              ),
            ],
          ),
        );

        return SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 1100),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Керування категоріями',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: isDark
                          ? AppColors.textPrimaryDark
                          : AppColors.textPrimaryLight,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Категорії дозволяють впорядковувати ваші документи за призначенням (FR8).',
                    style: TextStyle(
                      fontSize: 14,
                      color: isDark
                          ? AppColors.textSecondaryDark
                          : AppColors.textSecondaryLight,
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (isDesktop)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 3, child: listCard),
                        const SizedBox(width: 24),
                        Expanded(flex: 2, child: createCard),
                      ],
                    )
                  else
                    Column(
                      children: [
                        createCard,
                        const SizedBox(height: 20),
                        listCard,
                      ],
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
