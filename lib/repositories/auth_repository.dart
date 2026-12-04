import 'package:firebase_auth/firebase_auth.dart';

class AuthRepository {
  final FirebaseAuth _firebaseAuth;

  AuthRepository({FirebaseAuth? firebaseAuth})
      : _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance;

  Stream<User?> get authStateChanges => _firebaseAuth.authStateChanges();

  User? get currentUser => _firebaseAuth.currentUser;

  bool get isAuthenticated => _firebaseAuth.currentUser != null;

  Future<UserCredential> signIn({
    required String email,
    required String password,
  }) async {
    try {
      return await _firebaseAuth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } catch (e) {
      rethrow;
    }
  }

  Future<UserCredential> signUp({
    required String email,
    required String password,
    String? displayName,
  }) async {
    try {
      final credential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      if (displayName != null && displayName.trim().isNotEmpty) {
        await credential.user?.updateDisplayName(displayName.trim());
      }

      return credential;
    } catch (e) {
      rethrow;
    }
  }

  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _firebaseAuth.sendPasswordResetEmail(email: email.trim());
    } catch (e) {
      rethrow;
    }
  }

  Future<void> signOut() async {
    try {
      await _firebaseAuth.signOut();
    } catch (e) {
      rethrow;
    }
  }

  Future<void> updateProfile({String? displayName, String? photoURL}) async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user == null) {
        throw FirebaseAuthException(
          code: 'no-current-user',
          message: 'Користувач не авторизований',
        );
      }

      if (displayName != null) {
        await user.updateDisplayName(displayName.trim());
      }
      if (photoURL != null) {
        await user.updatePhotoURL(photoURL.trim());
      }

      await user.reload();
    } catch (e) {
      rethrow;
    }
  }

  Future<void> updatePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = _firebaseAuth.currentUser;
    if (user == null || user.email == null) {
      throw FirebaseAuthException(
        code: 'no-current-user',
        message: 'Користувач не авторизований',
      );
    }

    try {
      final AuthCredential credential = EmailAuthProvider.credential(
        email: user.email!,
        password: currentPassword,
      );
      await user.reauthenticateWithCredential(credential);
      await user.updatePassword(newPassword);
    } catch (e) {
      rethrow;
    }
  }

  Future<UserCredential?> signInWithGoogle() async {
    return null;
  }

  static String getErrorMessage(dynamic error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'user-not-found':
          return 'Користувача з такою електронною поштою не знайдено.';
        case 'wrong-password':
          return 'Невірний пароль. Спробуйте ще раз.';
        case 'invalid-credential':
          return 'Невірні облікові дані. Перевірте email та пароль.';
        case 'email-already-in-use':
          return 'Обліковий запис із такою електронною поштою вже існує.';
        case 'invalid-email':
          return 'Некоректний формат адреси електронної пошти.';
        case 'weak-password':
          return 'Пароль занадто простий. Він має містити щонайменше 6 символів.';
        case 'user-disabled':
          return 'Цей обліковий запис було заблоковано.';
        case 'too-many-requests':
          return 'Забагато невдалих спроб. Будь ласка, зачекайте декілька хвилин.';
        case 'requires-recent-login':
          return 'Ця дія вимагає недавнього входу в систему. Будь ласка, перезайдіть в акаунт.';
        case 'network-request-failed':
          return 'Помилка мережі. Перевірте підключення до Інтернету.';
        default:
          return error.message ?? 'Сталася помилка авторизації. Код: ${error.code}';
      }
    }
    return error.toString();
  }
}
