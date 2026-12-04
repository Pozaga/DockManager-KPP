import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';

/// Абстрактний репозиторій профілів користувачів у хмарній БД.
abstract interface class UserRepository {
  Future<UserModel?> getUser(String uid);
  Future<void> saveUser(UserModel user);
  Future<void> updateUserProfile({
    required String uid,
    String? displayName,
    String? photoUrl,
    String? theme,
  });
}

/// Реалізація репозиторію користувачів на базі Cloud Firestore (колекція `users`).
class FirestoreUserRepository implements UserRepository {
  final FirebaseFirestore _firestore;

  FirestoreUserRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _usersRef =>
      _firestore.collection('users');

  @override
  Future<UserModel?> getUser(String uid) async {
    if (uid.isEmpty) return null;
    final snapshot = await _usersRef.doc(uid).get();
    if (!snapshot.exists) return null;
    return UserModel.fromFirestore(snapshot);
  }

  @override
  Future<void> saveUser(UserModel user) async {
    await _usersRef.doc(user.userId).set(
          user.toFirestore(),
          SetOptions(merge: true),
        );
  }

  @override
  Future<void> updateUserProfile({
    required String uid,
    String? displayName,
    String? photoUrl,
    String? theme,
  }) async {
    if (uid.isEmpty) return;
    final updates = <String, dynamic>{};
    if (displayName != null) updates['displayName'] = displayName.trim();
    if (photoUrl != null) updates['photoUrl'] = photoUrl.trim();
    if (theme != null) updates['theme'] = theme;

    if (updates.isEmpty) return;

    await _usersRef.doc(uid).set(updates, SetOptions(merge: true));
  }
}
