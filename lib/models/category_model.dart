import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../core/utils/firestore_utils.dart';

/// Модель категорії документів (Category).
class CategoryModel {
  final String categoryId;
  final String ownerId;
  final String name;
  final Color color;
  final int documentCount;
  final DateTime createdAt;

  const CategoryModel({
    required this.categoryId,
    required this.ownerId,
    required this.name,
    required this.color,
    this.documentCount = 0,
    required this.createdAt,
  });

  CategoryModel copyWith({
    String? name,
    Color? color,
    int? documentCount,
  }) {
    return CategoryModel(
      categoryId: categoryId,
      ownerId: ownerId,
      name: name ?? this.name,
      color: color ?? this.color,
      documentCount: documentCount ?? this.documentCount,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'categoryId': categoryId,
        'ownerId': ownerId,
        'name': name,
        'colorValue': color.toARGB32(),
        'documentCount': documentCount,
        'createdAt': createdAt.toIso8601String(),
      };

  Map<String, dynamic> toFirestore() => {
        'categoryId': categoryId,
        'ownerId': ownerId,
        'name': name,
        'colorValue': color.toARGB32(),
        'createdAt': Timestamp.fromDate(createdAt),
      };

  factory CategoryModel.fromJson(Map<String, dynamic> json) => CategoryModel(
        categoryId: json['categoryId'] as String,
        ownerId: json['ownerId'] as String,
        name: json['name'] as String,
        color: Color(json['colorValue'] as int),
        documentCount: json['documentCount'] as int? ?? 0,
        createdAt: FirestoreUtils.parseDateTime(json['createdAt']),
      );

  factory CategoryModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return CategoryModel(
      categoryId: (data['categoryId'] as String?) ?? doc.id,
      ownerId: (data['ownerId'] as String?) ?? '',
      name: (data['name'] as String?) ?? 'Без назви',
      color: Color((data['colorValue'] as int?) ?? 0xFF2563EB),
      documentCount: (data['documentCount'] as int?) ?? 0,
      createdAt: FirestoreUtils.parseDateTime(data['createdAt']),
    );
  }
}
