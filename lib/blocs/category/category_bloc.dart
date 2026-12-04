import 'package:flutter_bloc/flutter_bloc.dart';
import '../../repositories/category_repository.dart';
import 'category_event.dart';
import 'category_state.dart';

class CategoryBloc extends Bloc<CategoryEvent, CategoryState> {
  final CategoryRepository _categoryRepository;

  CategoryBloc({required CategoryRepository categoryRepository})
      : _categoryRepository = categoryRepository,
        super(const CategoryInitial()) {
    on<LoadCategories>(_onLoadCategories);
    on<AddCategoryEvent>(_onAddCategory);
    on<UpdateCategoryEvent>(_onUpdateCategory);
    on<DeleteCategoryEvent>(_onDeleteCategory);
  }

  Future<void> _onLoadCategories(
    LoadCategories event,
    Emitter<CategoryState> emit,
  ) async {
    emit(const CategoryLoading());
    try {
      final categories = await _categoryRepository.getCategories();
      emit(CategoryLoaded(categories));
    } catch (e) {
      emit(CategoryError('Не вдалося завантажити категорії: $e'));
    }
  }

  Future<void> _onAddCategory(
    AddCategoryEvent event,
    Emitter<CategoryState> emit,
  ) async {
    try {
      await _categoryRepository.addCategory(
        name: event.name,
        color: event.color,
      );
      final categories = await _categoryRepository.getCategories();
      emit(CategoryLoaded(categories));
    } catch (e) {
      emit(CategoryError('Не вдалося додати категорію: $e'));
    }
  }

  Future<void> _onUpdateCategory(
    UpdateCategoryEvent event,
    Emitter<CategoryState> emit,
  ) async {
    try {
      await _categoryRepository.updateCategory(
        categoryId: event.categoryId,
        name: event.name,
        color: event.color,
      );
      final categories = await _categoryRepository.getCategories();
      emit(CategoryLoaded(categories));
    } catch (e) {
      emit(CategoryError('Не вдалося оновити категорію: $e'));
    }
  }

  Future<void> _onDeleteCategory(
    DeleteCategoryEvent event,
    Emitter<CategoryState> emit,
  ) async {
    final effectiveCount = event.actualDocumentCount >= 0
        ? event.actualDocumentCount
        : event.category.documentCount;

    if (effectiveCount > 0) {
      emit(CategoryError(
        'Неможливо видалити категорію «${event.category.name}», оскільки вона містить $effectiveCount документів!',
      ));
      final categories = await _categoryRepository.getCategories();
      emit(CategoryLoaded(categories));
      return;
    }

    try {
      await _categoryRepository.deleteCategory(event.category.categoryId);
      final categories = await _categoryRepository.getCategories();
      emit(CategoryLoaded(categories));
    } catch (e) {
      emit(CategoryError('Не вдалося видалити категорію: $e'));
      try {
        final categories = await _categoryRepository.getCategories();
        emit(CategoryLoaded(categories));
      } catch (_) {}
    }
  }
}
