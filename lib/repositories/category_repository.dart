import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../data/mock_data.dart';
import '../models/category_model.dart';
import '../services/preferences_service.dart';

abstract interface class CategoryRepository {
  Future<List<CategoryModel>> getCategories();
  Future<CategoryModel> addCategory({required String name, required Color color});
  Future<CategoryModel> updateCategory({
    required String categoryId,
    required String name,
    required Color color,
  });
  Future<void> deleteCategory(String categoryId);
}

/// Реалізація репозиторію категорій на базі Cloud Firestore (колекція `categories`).
class FirestoreCategoryRepository implements CategoryRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final PreferencesService? _preferencesService;

  FirestoreCategoryRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    PreferencesService? preferencesService,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance,
        _preferencesService = preferencesService;

  CollectionReference<Map<String, dynamic>> get _categoriesRef =>
      _firestore.collection('categories');

  String get _currentUid => _auth.currentUser?.uid ?? '';

  /// Повертає базові категорії користувача згідно з FR1 специфікації.
  List<CategoryModel> _buildDefaultCategories(String ownerId) {
    final now = DateTime.now();
    return [
      CategoryModel(
        categoryId: '${ownerId}_cat_personal',
        ownerId: ownerId,
        name: 'Особисті',
        color: AppColors.categoryPersonal,
        createdAt: now,
      ),
      CategoryModel(
        categoryId: '${ownerId}_cat_transport',
        ownerId: ownerId,
        name: 'Транспорт',
        color: AppColors.categoryTransport,
        createdAt: now.add(const Duration(milliseconds: 10)),
      ),
      CategoryModel(
        categoryId: '${ownerId}_cat_finance',
        ownerId: ownerId,
        name: 'Фінанси',
        color: AppColors.categoryFinance,
        createdAt: now.add(const Duration(milliseconds: 20)),
      ),
      CategoryModel(
        categoryId: '${ownerId}_cat_education',
        ownerId: ownerId,
        name: 'Освіта',
        color: AppColors.categoryEducation,
        createdAt: now.add(const Duration(milliseconds: 30)),
      ),
      CategoryModel(
        categoryId: '${ownerId}_cat_housing',
        ownerId: ownerId,
        name: 'Житло',
        color: AppColors.categoryHousing,
        createdAt: now.add(const Duration(milliseconds: 40)),
      ),
    ];
  }

  @override
  Future<List<CategoryModel>> getCategories() async {
    final uid = _currentUid;
    if (uid.isEmpty) {
      return const [];
    }

    try {
      final snapshot =
          await _categoriesRef.where('ownerId', isEqualTo: uid).get();

      if (snapshot.docs.isEmpty) {
        // Автоматичне створення набору категорій за замовчуванням (FR1)
        final defaults = _buildDefaultCategories(uid);
        final batch = _firestore.batch();
        for (final cat in defaults) {
          batch.set(_categoriesRef.doc(cat.categoryId), cat.toFirestore());
        }
        await batch.commit();
        await _preferencesService?.saveCategories(defaults);
        return defaults;
      }

      final categories = snapshot.docs
          .map((doc) => CategoryModel.fromFirestore(doc))
          .toList()
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

      await _preferencesService?.saveCategories(categories);
      return categories;
    } catch (e) {
      final cached = _preferencesService?.getSavedCategories();
      if (cached != null && cached.isNotEmpty) {
        return cached.where((c) => c.ownerId == uid).toList();
      }
      rethrow;
    }
  }

  @override
  Future<CategoryModel> addCategory({
    required String name,
    required Color color,
  }) async {
    final uid = _currentUid;
    if (uid.isEmpty) {
      throw Exception('Користувач не авторизований');
    }

    final docRef = _categoriesRef.doc();
    final newCategory = CategoryModel(
      categoryId: docRef.id,
      ownerId: uid,
      name: name.trim(),
      color: color,
      documentCount: 0,
      createdAt: DateTime.now(),
    );

    await docRef.set(newCategory.toFirestore());
    return newCategory;
  }

  @override
  Future<CategoryModel> updateCategory({
    required String categoryId,
    required String name,
    required Color color,
  }) async {
    final uid = _currentUid;
    if (uid.isEmpty) {
      throw Exception('Користувач не авторизований');
    }

    final docRef = _categoriesRef.doc(categoryId);
    await docRef.update({
      'name': name.trim(),
      'colorValue': color.toARGB32(),
    });

    final updatedDoc = await docRef.get();
    return CategoryModel.fromFirestore(updatedDoc);
  }

  @override
  Future<void> deleteCategory(String categoryId) async {
    final uid = _currentUid;
    if (uid.isEmpty) {
      throw Exception('Користувач не авторизований');
    }

    // Перевірка наявності документів у категорії безпосередньо у Firestore (FR8)
    final linkedDocs = await _firestore
        .collection('documents')
        .where('ownerId', isEqualTo: uid)
        .where('categoryId', isEqualTo: categoryId)
        .limit(1)
        .get();

    if (linkedDocs.docs.isNotEmpty) {
      throw Exception('Неможливо видалити категорію, що містить документи');
    }

    await _categoriesRef.doc(categoryId).delete();
  }
}

/// Локальний мок-репозиторій для модульних тестів та автономного режиму.
class MockCategoryRepository implements CategoryRepository {
  final PreferencesService? _preferencesService;
  late final List<CategoryModel> _categories;

  MockCategoryRepository({PreferencesService? preferencesService})
      : _preferencesService = preferencesService {
    if (_preferencesService != null) {
      final saved = _preferencesService!.getSavedCategories();
      if (saved != null && saved.isNotEmpty) {
        _categories = List.from(saved);
      } else {
        _categories = List.from(MockData.categories);
        _preferencesService!.saveCategories(_categories);
      }
    } else {
      _categories = List.from(MockData.categories);
    }
  }

  @override
  Future<List<CategoryModel>> getCategories() async {
    await Future.delayed(const Duration(milliseconds: 100));
    return List.unmodifiable(_categories);
  }

  @override
  Future<CategoryModel> addCategory({
    required String name,
    required Color color,
  }) async {
    await Future.delayed(const Duration(milliseconds: 100));
    final newCategory = CategoryModel(
      categoryId: 'cat_${DateTime.now().millisecondsSinceEpoch}',
      ownerId: 'usr_001',
      name: name.trim(),
      color: color,
      documentCount: 0,
      createdAt: DateTime.now(),
    );
    _categories.add(newCategory);
    await _preferencesService?.saveCategories(_categories);
    return newCategory;
  }

  @override
  Future<CategoryModel> updateCategory({
    required String categoryId,
    required String name,
    required Color color,
  }) async {
    await Future.delayed(const Duration(milliseconds: 100));
    final index = _categories.indexWhere((c) => c.categoryId == categoryId);
    if (index == -1) {
      throw Exception('Категорію не знайдено');
    }
    final updated = _categories[index].copyWith(
      name: name.trim(),
      color: color,
    );
    _categories[index] = updated;
    await _preferencesService?.saveCategories(_categories);
    return updated;
  }

  @override
  Future<void> deleteCategory(String categoryId) async {
    await Future.delayed(const Duration(milliseconds: 100));
    final cat = _categories.firstWhere(
      (c) => c.categoryId == categoryId,
      orElse: () => throw Exception('Категорію не знайдено'),
    );
    if (cat.documentCount > 0) {
      throw Exception('Неможливо видалити категорію, що містить документи');
    }
    _categories.removeWhere((c) => c.categoryId == categoryId);
    await _preferencesService?.saveCategories(_categories);
  }
}
