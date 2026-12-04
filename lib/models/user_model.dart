import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/utils/firestore_utils.dart';

/// Модель користувача застосунку (User).
class UserModel {
  final String userId;
  final String email;
  final String displayName;
  final String? photoUrl;
  final String theme; // 'light', 'dark', 'system'
  final DateTime createdAt;

  const UserModel({
    required this.userId,
    required this.email,
    required this.displayName,
    this.photoUrl,
    this.theme = 'system',
    required this.createdAt,
  });

  UserModel copyWith({
    String? displayName,
    String? photoUrl,
    String? theme,
    bool clearPhoto = false,
  }) {
    return UserModel(
      userId: userId,
      email: email,
      displayName: displayName ?? this.displayName,
      photoUrl: clearPhoto ? null : (photoUrl ?? this.photoUrl),
      theme: theme ?? this.theme,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toFirestore() => {
        'userId': userId,
        'email': email,
        'displayName': displayName,
        'photoUrl': photoUrl,
        'theme': theme,
        'createdAt': Timestamp.fromDate(createdAt),
      };

  factory UserModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return UserModel.fromMap(data, id: doc.id);
  }

  factory UserModel.fromMap(Map<String, dynamic> data, {String? id}) {
    return UserModel(
      userId: (data['userId'] as String?) ?? id ?? '',
      email: (data['email'] as String?) ?? '',
      displayName: (data['displayName'] as String?) ?? 'Користувач',
      photoUrl: data['photoUrl'] as String?,
      theme: (data['theme'] as String?) ?? 'system',
      createdAt: FirestoreUtils.parseDateTime(data['createdAt']),
    );
  }
}
