import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/mock_data.dart';
import '../../models/user_model.dart';
import '../../repositories/auth_repository.dart';
import '../../repositories/user_repository.dart';
import '../../services/analytics_service.dart';
import '../../services/preferences_service.dart';
import 'auth_event.dart';
import 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final AuthRepository _authRepository;
  final PreferencesService _preferencesService;
  final UserRepository? _userRepository;

  AuthBloc({
    required AuthRepository authRepository,
    required PreferencesService preferencesService,
    UserRepository? userRepository,
  })  : _authRepository = authRepository,
        _preferencesService = preferencesService,
        _userRepository = userRepository,
        super(const AuthInitial()) {
    on<AuthCheckRequested>(_onAuthCheckRequested);
    on<LoginSubmitted>(_onLoginSubmitted);
    on<SignUpSubmitted>(_onSignUpSubmitted);
    on<PasswordResetSubmitted>(_onPasswordResetSubmitted);
    on<SignOutSubmitted>(_onSignOutSubmitted);
  }

  Future<void> _ensureUserInFirestore({
    required String uid,
    required String email,
    required String displayName,
    String? photoUrl,
  }) async {
    if (_userRepository == null || uid.isEmpty) return;
    try {
      final existing = await _userRepository!.getUser(uid);
      if (existing == null) {
        final themeMode = _preferencesService.getThemeMode();
        await _userRepository!.saveUser(
          UserModel(
            userId: uid,
            email: email,
            displayName: displayName,
            photoUrl: photoUrl,
            theme: themeMode.name,
            createdAt: DateTime.now(),
          ),
        );
      }
    } catch (_) {
      // Не блокуємо вхід, якщо Firestore тимчасово недоступний або не налаштований
    }
  }

  Future<void> _onAuthCheckRequested(
    AuthCheckRequested event,
    Emitter<AuthState> emit,
  ) async {
    var user = _authRepository.currentUser;
    if (user == null) {
      try {
        user = await _authRepository.authStateChanges.first
            .timeout(const Duration(seconds: 2));
      } catch (_) {}
    }
    final savedEmail = _preferencesService.getRememberedEmail();

    if (user != null) {
      final email = user.email ?? savedEmail ?? MockData.currentUser.email;
      final displayName =
          user.displayName ?? MockData.currentUser.displayName;
      await _ensureUserInFirestore(
        uid: user.uid,
        email: email,
        displayName: displayName,
        photoUrl: user.photoURL,
      );
      emit(Authenticated(
        user: user,
        email: email,
        displayName: displayName,
      ));
    } else {
      emit(Unauthenticated(savedEmail: savedEmail));
    }
  }

  Future<void> _onLoginSubmitted(
    LoginSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      final credential = await _authRepository.signIn(
        email: event.email,
        password: event.password,
      );

      if (event.rememberMe) {
        await _preferencesService.setRememberedEmail(event.email);
      } else {
        await _preferencesService.clearRememberedEmail();
      }

      await AnalyticsService().logLogin(method: 'email_password');

      final user = credential.user;
      final email = user?.email ?? event.email;
      final displayName =
          user?.displayName ?? MockData.currentUser.displayName;

      if (user != null) {
        await _ensureUserInFirestore(
          uid: user.uid,
          email: email,
          displayName: displayName,
          photoUrl: user.photoURL,
        );
      }

      emit(Authenticated(
        user: user,
        email: email,
        displayName: displayName,
      ));
    } catch (e) {
      final errorMessage = AuthRepository.getErrorMessage(e);
      emit(AuthFailure(errorMessage));
      final savedEmail = _preferencesService.getRememberedEmail();
      emit(Unauthenticated(savedEmail: savedEmail));
    }
  }

  Future<void> _onSignUpSubmitted(
    SignUpSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      final credential = await _authRepository.signUp(
        email: event.email,
        password: event.password,
        displayName: event.displayName,
      );

      await _preferencesService.setRememberedEmail(event.email);
      await _preferencesService.setCachedUserName(event.displayName);

      await AnalyticsService().logSignUp(method: 'email_password');

      final user = credential.user;
      if (user != null && _userRepository != null) {
        try {
          await _userRepository!.saveUser(
            UserModel(
              userId: user.uid,
              email: user.email ?? event.email,
              displayName: event.displayName.trim(),
              photoUrl: user.photoURL,
              theme: _preferencesService.getThemeMode().name,
              createdAt: DateTime.now(),
            ),
          );
        } catch (_) {}
      }

      emit(Authenticated(
        user: user,
        email: user?.email ?? event.email,
        displayName: event.displayName,
      ));
    } catch (e) {
      final errorMessage = AuthRepository.getErrorMessage(e);
      emit(AuthFailure(errorMessage));
      final savedEmail = _preferencesService.getRememberedEmail();
      emit(Unauthenticated(savedEmail: savedEmail));
    }
  }

  Future<void> _onPasswordResetSubmitted(
    PasswordResetSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    try {
      await _authRepository.sendPasswordResetEmail(event.email);
      emit(PasswordResetSent(event.email));
    } catch (e) {
      final errorMessage = AuthRepository.getErrorMessage(e);
      emit(AuthFailure(errorMessage));
    }
  }

  Future<void> _onSignOutSubmitted(
    SignOutSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      await _authRepository.signOut();
      final savedEmail = _preferencesService.getRememberedEmail();
      emit(Unauthenticated(savedEmail: savedEmail));
    } catch (e) {
      emit(AuthFailure(e.toString()));
    }
  }
}
