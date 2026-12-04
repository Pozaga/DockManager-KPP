import 'package:cloud_firestore/cloud_firestore.dart';

/// Допоміжні функції для серіалізації та десеріалізації даних Firestore.
class FirestoreUtils {
  FirestoreUtils._();

  /// Безпечно перетворює Firestore [Timestamp], [DateTime] або ISO-рядок у [DateTime].
  static DateTime parseDateTime(dynamic value, {DateTime? fallback}) {
    if (value is Timestamp) {
      return value.toDate();
    }
    if (value is DateTime) {
      return value;
    }
    if (value is String && value.isNotEmpty) {
      return DateTime.tryParse(value) ?? fallback ?? DateTime.now();
    }
    if (value is int) {
      return DateTime.fromMillisecondsSinceEpoch(value);
    }
    return fallback ?? DateTime.now();
  }

  /// Безпечно перетворює необов'язкове поле дати.
  static DateTime? parseNullableDateTime(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String && value.isNotEmpty) {
      return DateTime.tryParse(value);
    }
    if (value is int) {
      return DateTime.fromMillisecondsSinceEpoch(value);
    }
    return null;
  }
}
