import 'package:flutter/material.dart';
import '../../models/category_model.dart';

abstract class CategoryEvent {
  const CategoryEvent();
}

class LoadCategories extends CategoryEvent {
  const LoadCategories();
}

class AddCategoryEvent extends CategoryEvent {
  final String name;
  final Color color;

  const AddCategoryEvent({
    required this.name,
    required this.color,
  });
}

class UpdateCategoryEvent extends CategoryEvent {
  final String categoryId;
  final String name;
  final Color color;

  const UpdateCategoryEvent({
    required this.categoryId,
    required this.name,
    required this.color,
  });
}

class DeleteCategoryEvent extends CategoryEvent {
  final CategoryModel category;
  final int actualDocumentCount;

  const DeleteCategoryEvent(
    this.category, {
    this.actualDocumentCount = -1,
  });
}
