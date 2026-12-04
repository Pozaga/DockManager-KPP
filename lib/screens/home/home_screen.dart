import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../blocs/category/category_bloc.dart';
import '../../blocs/category/category_state.dart';
import '../../blocs/document/document_bloc.dart';
import '../../blocs/document/document_event.dart';
import '../../blocs/document/document_state.dart';
import '../../blocs/profile/profile_bloc.dart';
import '../../blocs/profile/profile_state.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/category_badge.dart';
import '../../core/widgets/custom_button.dart';
import '../../core/widgets/stat_card.dart';
import '../../core/widgets/status_badge.dart';
import '../../models/category_model.dart';
import '../../models/document_model.dart';
import '../documents/delete_confirmation_dialog.dart';
import '../documents/document_detail_screen.dart';
import '../documents/document_form_screen.dart';

/// Головний екран: зведення, список документів, пошук і фільтрація (FR4, Рис. 4).
/// Повністю інтегрований із DocumentBloc, CategoryBloc та ProfileBloc.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openCreateDocument() async {
    await Navigator.of(context).push<DocumentModel>(
      MaterialPageRoute(builder: (context) => const DocumentFormScreen()),
    );
  }

  void _openDocumentDetails(DocumentModel doc) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => DocumentDetailScreen(document: doc),
      ),
    );
  }

  void _openEditDocument(DocumentModel doc) async {
    await Navigator.of(context).push<DocumentModel>(
      MaterialPageRoute(builder: (context) => DocumentFormScreen(document: doc)),
    );
  }

  void _deleteDocument(DocumentModel doc) {
    showDialog(
      context: context,
      builder: (dialogCtx) => DeleteConfirmationDialog(
        documentTitle: doc.title,
        onConfirm: () {
          context.read<DocumentBloc>().add(
                DeleteDocumentEvent(
                  documentId: doc.documentId,
                  documentTitle: doc.title,
                ),
              );
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Документ «${doc.title}» видалено'),
              backgroundColor: AppColors.statusActive,
            ),
          );
        },
      ),
    );
  }

  Color _getCategoryColor(
    String catId,
    String catName,
    List<CategoryModel> categories,
  ) {
    for (final cat in categories) {
      if (cat.categoryId == catId || cat.name == catName) {
        return cat.color;
      }
    }
    switch (catName) {
      case 'Особисті':
        return AppColors.categoryPersonal;
      case 'Транспорт':
        return AppColors.categoryTransport;
      case 'Фінанси':
        return AppColors.categoryFinance;
      case 'Освіта':
        return AppColors.categoryEducation;
      case 'Житло':
        return AppColors.categoryHousing;
      default:
        return AppColors.categoryMedical;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final categoryState = context.watch<CategoryBloc>().state;
    final categories = categoryState is CategoryLoaded
        ? categoryState.categories
        : const <CategoryModel>[];

    return BlocBuilder<DocumentBloc, DocumentState>(
      builder: (context, state) {
        if (state is DocumentLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        if (state is DocumentError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 48, color: Colors.red),
                  const SizedBox(height: 12),
                  Text(
                    state.message,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  CustomButton(
                    text: 'Повторити',
                    onPressed: () =>
                        context.read<DocumentBloc>().add(const LoadDocuments()),
                  ),
                ],
              ),
            ),
          );
        }

        final docState = state is DocumentLoaded
            ? state
            : const DocumentLoaded(allDocuments: [], filteredDocuments: []);

        final documents = docState.filteredDocuments;
        final hasAnyDocuments = docState.allDocuments.isNotEmpty;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 1200),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  LayoutBuilder(
                    builder: (context, topConstraints) {
                      final isCompact = topConstraints.maxWidth < 640;
                      if (isCompact) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Головна',
                                  style: TextStyle(
                                    fontSize: 26,
                                    fontWeight: FontWeight.bold,
                                    color: isDark
                                        ? AppColors.textPrimaryDark
                                        : AppColors.textPrimaryLight,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                BlocBuilder<ProfileBloc, ProfileState>(
                                  builder: (context, profState) {
                                    final name = profState is ProfileLoaded
                                        ? profState.displayName
                                        : 'Користувач';
                                    return Text(
                                      'Вітаємо, $name',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: isDark
                                            ? AppColors.textSecondaryDark
                                            : AppColors.textSecondaryLight,
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            CustomButton(
                              text: 'Додати документ',
                              icon: Icons.add,
                              variant: ButtonVariant.primary,
                              onPressed: _openCreateDocument,
                            ),
                          ],
                        );
                      }
                      return Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Головна',
                                  style: TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.bold,
                                    color: isDark
                                        ? AppColors.textPrimaryDark
                                        : AppColors.textPrimaryLight,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                BlocBuilder<ProfileBloc, ProfileState>(
                                  builder: (context, profState) {
                                    final name = profState is ProfileLoaded
                                        ? profState.displayName
                                        : 'Користувач';
                                    return Text(
                                      'Вітаємо, $name',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: isDark
                                            ? AppColors.textSecondaryDark
                                            : AppColors.textSecondaryLight,
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          CustomButton(
                            text: 'Додати документ',
                            icon: Icons.add,
                            variant: ButtonVariant.primary,
                            onPressed: _openCreateDocument,
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 24),

                  // Лічильники зведення статусів
                  LayoutBuilder(
                    builder: (context, statConstraints) {
                      final isCompact = statConstraints.maxWidth < 760;
                      if (isCompact) {
                        return Column(
                          children: [
                            Row(
                              children: [
                                StatCard(
                                  title: 'Усього',
                                  count: docState.totalCount,
                                  isSelected: docState.selectedStatus == null,
                                  onTap: () {
                                    context
                                        .read<DocumentBloc>()
                                        .add(const FilterByStatusEvent(null));
                                  },
                                ),
                                const SizedBox(width: 12),
                                StatCard(
                                  title: 'Спливають скоро',
                                  count: docState.expiringCount,
                                  accentColor: AppColors.statusExpiring,
                                  isSelected: docState.selectedStatus ==
                                      DocumentStatus.expiring,
                                  onTap: () {
                                    context.read<DocumentBloc>().add(
                                          const FilterByStatusEvent(
                                              DocumentStatus.expiring),
                                        );
                                  },
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                StatCard(
                                  title: 'Прострочені',
                                  count: docState.expiredCount,
                                  accentColor: AppColors.statusExpired,
                                  isSelected: docState.selectedStatus ==
                                      DocumentStatus.expired,
                                  onTap: () {
                                    context.read<DocumentBloc>().add(
                                          const FilterByStatusEvent(
                                              DocumentStatus.expired),
                                        );
                                  },
                                ),
                              ],
                            ),
                          ],
                        );
                      }

                      return Row(
                        children: [
                          StatCard(
                            title: 'Усього',
                            count: docState.totalCount,
                            isSelected: docState.selectedStatus == null,
                            onTap: () {
                              context
                                  .read<DocumentBloc>()
                                  .add(const FilterByStatusEvent(null));
                            },
                          ),
                          const SizedBox(width: 16),
                          StatCard(
                            title: 'Спливають скоро',
                            count: docState.expiringCount,
                            accentColor: AppColors.statusExpiring,
                            isSelected: docState.selectedStatus ==
                                DocumentStatus.expiring,
                            onTap: () {
                              context.read<DocumentBloc>().add(
                                    const FilterByStatusEvent(
                                        DocumentStatus.expiring),
                                  );
                            },
                          ),
                          const SizedBox(width: 16),
                          StatCard(
                            title: 'Прострочені',
                            count: docState.expiredCount,
                            accentColor: AppColors.statusExpired,
                            isSelected: docState.selectedStatus ==
                                DocumentStatus.expired,
                            onTap: () {
                              context.read<DocumentBloc>().add(
                                    const FilterByStatusEvent(
                                        DocumentStatus.expired),
                                  );
                            },
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 28),

                  // Панель пошуку та фільтрів
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.surfaceDark
                          : AppColors.surfaceLight,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isDark
                            ? AppColors.borderDark
                            : AppColors.borderLight,
                      ),
                    ),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final isNarrow = constraints.maxWidth < 680;

                        final searchWidget = TextField(
                          controller: _searchController,
                          onChanged: (val) {
                            context
                                .read<DocumentBloc>()
                                .add(SearchDocumentsEvent(val.trim()));
                          },
                          decoration: InputDecoration(
                            hintText: 'Пошук документів...',
                            prefixIcon: const Icon(Icons.search, size: 20),
                            isDense: true,
                            suffixIcon: docState.searchQuery.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.clear, size: 18),
                                    onPressed: () {
                                      _searchController.clear();
                                      context
                                          .read<DocumentBloc>()
                                          .add(const SearchDocumentsEvent(''));
                                    },
                                  )
                                : null,
                          ),
                        );

                        final categoryNames = {
                          'all',
                          ...categories.map((c) => c.name),
                        };
                        final selectedCategory =
                            categoryNames.contains(docState.selectedCategory)
                                ? docState.selectedCategory
                                : 'all';

                        final categoryWidget = DropdownButtonFormField<String>(
                          key: ValueKey('cat_$selectedCategory'),
                          isExpanded: true,
                          initialValue: selectedCategory,
                          decoration: const InputDecoration(
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(
                                horizontal: 12, vertical: 12),
                          ),
                          items: [
                            const DropdownMenuItem(
                              value: 'all',
                              child: Text('Всі категорії'),
                            ),
                            ...categories.map(
                              (c) => DropdownMenuItem(
                                value: c.name,
                                child: Text(c.name),
                              ),
                            ),
                          ],
                          onChanged: (val) {
                            if (val != null) {
                              context
                                  .read<DocumentBloc>()
                                  .add(FilterByCategoryEvent(val));
                            }
                          },
                        );

                        final statusWidget =
                            DropdownButtonFormField<DocumentStatus?>(
                          key: ValueKey('status_${docState.selectedStatus}'),
                          isExpanded: true,
                          initialValue: docState.selectedStatus,
                          decoration: const InputDecoration(
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(
                                horizontal: 12, vertical: 12),
                          ),
                          items: const [
                            DropdownMenuItem(
                                value: null, child: Text('Всі статуси')),
                            DropdownMenuItem(
                                value: DocumentStatus.active,
                                child: Text('Дійсні')),
                            DropdownMenuItem(
                                value: DocumentStatus.expiring,
                                child: Text('Спливають скоро')),
                            DropdownMenuItem(
                                value: DocumentStatus.expired,
                                child: Text('Прострочені')),
                            DropdownMenuItem(
                                value: DocumentStatus.permanent,
                                child: Text('Безстрокові')),
                          ],
                          onChanged: (val) {
                            context
                                .read<DocumentBloc>()
                                .add(FilterByStatusEvent(val));
                          },
                        );

                        if (isNarrow) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              searchWidget,
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(child: categoryWidget),
                                  const SizedBox(width: 12),
                                  Expanded(child: statusWidget),
                                ],
                              ),
                            ],
                          );
                        }

                        return Row(
                          children: [
                            Expanded(
                              flex: 5,
                              child: searchWidget,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              flex: 3,
                              child: categoryWidget,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              flex: 3,
                              child: statusWidget,
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Таблиця документів
                  Container(
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.surfaceDark
                          : AppColors.surfaceLight,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isDark
                            ? AppColors.borderDark
                            : AppColors.borderLight,
                      ),
                    ),
                    child: documents.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.symmetric(
                                vertical: 48, horizontal: 24),
                            child: Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    hasAnyDocuments
                                        ? Icons.search_off_outlined
                                        : Icons.folder_open_outlined,
                                    size: 48,
                                    color: isDark
                                        ? AppColors.textSecondaryDark
                                        : AppColors.textMutedLight,
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    hasAnyDocuments
                                        ? 'Нічого не знайдено'
                                        : 'У вас ще немає документів',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: isDark
                                          ? AppColors.textPrimaryDark
                                          : AppColors.textPrimaryLight,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    hasAnyDocuments
                                        ? 'Спробуйте змінити фільтри або пошуковий запит'
                                        : 'Додайте перший документ до хмарного каталогу Firestore',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: isDark
                                          ? AppColors.textSecondaryDark
                                          : AppColors.textSecondaryLight,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  if (hasAnyDocuments)
                                    CustomButton(
                                      text: 'Скинути фільтри',
                                      variant: ButtonVariant.secondary,
                                      onPressed: () {
                                        _searchController.clear();
                                        context.read<DocumentBloc>().add(
                                            const SearchDocumentsEvent(''));
                                        context.read<DocumentBloc>().add(
                                            const FilterByCategoryEvent('all'));
                                        context.read<DocumentBloc>().add(
                                            const FilterByStatusEvent(null));
                                      },
                                    )
                                  else
                                    CustomButton(
                                      text: 'Додати документ',
                                      icon: Icons.add,
                                      variant: ButtonVariant.primary,
                                      onPressed: _openCreateDocument,
                                    ),
                                ],
                              ),
                            ),
                          )
                        : LayoutBuilder(
                            builder: (context, tableConstraints) {
                              const double minTableWidth = 760.0;
                              final bool needsScroll =
                                  tableConstraints.maxWidth < minTableWidth;
                              final double actualWidth = needsScroll
                                  ? minTableWidth
                                  : tableConstraints.maxWidth;

                              return SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                physics: needsScroll
                                    ? const ClampingScrollPhysics()
                                    : const NeverScrollableScrollPhysics(),
                                child: SizedBox(
                                  width: actualWidth,
                                  child: Column(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 20, vertical: 14),
                                        decoration: BoxDecoration(
                                          color: isDark
                                              ? const Color(0xFF0F172A)
                                              : const Color(0xFFF8FAFC),
                                          borderRadius:
                                              const BorderRadius.vertical(
                                                  top: Radius.circular(12)),
                                          border: Border(
                                            bottom: BorderSide(
                                              color: isDark
                                                  ? AppColors.borderDark
                                                  : AppColors.borderLight,
                                            ),
                                          ),
                                        ),
                                        child: const Row(
                                          children: [
                                            SizedBox(width: 32),
                                            Expanded(
                                              flex: 4,
                                              child: Text(
                                                'Назва',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.bold,
                                                    color: AppColors
                                                        .textMutedLight),
                                              ),
                                            ),
                                            Expanded(
                                              flex: 3,
                                              child: Text(
                                                'Категорія',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.bold,
                                                    color: AppColors
                                                        .textMutedLight),
                                              ),
                                            ),
                                            Expanded(
                                              flex: 2,
                                              child: Text(
                                                'Дійсний до',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.bold,
                                                    color: AppColors
                                                        .textMutedLight),
                                              ),
                                            ),
                                            Expanded(
                                              flex: 4,
                                              child: Text(
                                                'Статус',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.bold,
                                                    color: AppColors
                                                        .textMutedLight),
                                              ),
                                            ),
                                            SizedBox(
                                              width: 65,
                                              child: Text(
                                                'Файли',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.bold,
                                                    color: AppColors
                                                        .textMutedLight),
                                              ),
                                            ),
                                            SizedBox(width: 40),
                                          ],
                                        ),
                                      ),
                                      ListView.separated(
                                        shrinkWrap: true,
                                        physics:
                                            const NeverScrollableScrollPhysics(),
                                        itemCount: documents.length,
                                        separatorBuilder: (context, index) =>
                                            Divider(
                                          height: 1,
                                          color: isDark
                                              ? AppColors.borderDark
                                              : AppColors.borderLight,
                                        ),
                                        itemBuilder: (context, index) {
                                          final doc = documents[index];
                                          return InkWell(
                                            onTap: () =>
                                                _openDocumentDetails(doc),
                                            child: Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 20,
                                                      vertical: 14),
                                              child: Row(
                                                children: [
                                                  const Icon(
                                                      Icons
                                                          .description_outlined,
                                                      size: 20,
                                                      color:
                                                          AppColors.primary),
                                                  const SizedBox(width: 12),
                                                  Expanded(
                                                    flex: 4,
                                                    child: Text(
                                                      doc.title,
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: TextStyle(
                                                        fontSize: 14,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        color: isDark
                                                            ? AppColors
                                                                .textPrimaryDark
                                                            : AppColors
                                                                .textPrimaryLight,
                                                      ),
                                                    ),
                                                  ),
                                                  Expanded(
                                                    flex: 3,
                                                    child: CategoryBadge(
                                                      name: doc.categoryName,
                                                      color: _getCategoryColor(
                                                        doc.categoryId,
                                                        doc.categoryName,
                                                        categories,
                                                      ),
                                                    ),
                                                  ),
                                                  Expanded(
                                                    flex: 2,
                                                    child: Text(
                                                      doc.formattedExpiryDate,
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: TextStyle(
                                                        fontSize: 13,
                                                        color: isDark
                                                            ? AppColors
                                                                .textSecondaryDark
                                                            : AppColors
                                                                .textSecondaryLight,
                                                      ),
                                                    ),
                                                  ),
                                                  Expanded(
                                                    flex: 4,
                                                    child: Align(
                                                      alignment:
                                                          Alignment.centerLeft,
                                                      child: StatusBadge(
                                                          status: doc.status),
                                                    ),
                                                  ),
                                                  SizedBox(
                                                    width: 65,
                                                    child: Row(
                                                      children: [
                                                        const Icon(
                                                            Icons.attach_file,
                                                            size: 16,
                                                            color: AppColors
                                                                .textMutedLight),
                                                        const SizedBox(
                                                            width: 4),
                                                        Text(
                                                          '${doc.attachments.length}',
                                                          style: TextStyle(
                                                            fontSize: 13,
                                                            color: isDark
                                                                ? AppColors
                                                                    .textSecondaryDark
                                                                : AppColors
                                                                    .textSecondaryLight,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                  SizedBox(
                                                    width: 40,
                                                    child:
                                                        PopupMenuButton<String>(
                                                      icon: const Icon(
                                                          Icons.more_vert,
                                                          size: 20),
                                                      tooltip:
                                                          'Дії з документом',
                                                      onSelected: (action) {
                                                        if (action == 'open') {
                                                          _openDocumentDetails(
                                                              doc);
                                                        }
                                                        if (action == 'edit') {
                                                          _openEditDocument(
                                                              doc);
                                                        }
                                                        if (action ==
                                                            'delete') {
                                                          _deleteDocument(doc);
                                                        }
                                                      },
                                                      itemBuilder: (context) =>
                                                          const [
                                                        PopupMenuItem(
                                                            value: 'open',
                                                            child: Text(
                                                                'Відкрити')),
                                                        PopupMenuItem(
                                                            value: 'edit',
                                                            child: Text(
                                                                'Редагувати')),
                                                        PopupMenuItem(
                                                            value: 'delete',
                                                            child: Text(
                                                                'Видалити',
                                                                style: TextStyle(
                                                                    color: Colors
                                                                        .red))),
                                                      ],
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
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
