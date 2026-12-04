import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/mock_data.dart';
import '../../models/user_model.dart';
import '../../repositories/auth_repository.dart';
import '../../repositories/user_repository.dart';
import '../../services/preferences_service.dart';
import 'profile_event.dart';
import 'profile_state.dart';

class ProfileBloc extends Bloc<ProfileEvent, ProfileState> {
  final AuthRepository _authRepository;
  final PreferencesService _preferencesService;
  final UserRepository? _userRepository;

  ProfileBloc({
    required AuthRepository authRepository,
    required PreferencesService preferencesService,
    UserRepository? userRepository,
  })  : _authRepository = authRepository,
        _preferencesService = preferencesService,
        _userRepository = userRepository,
        super(const ProfileInitial()) {
    on<LoadProfileEvent>(_onLoadProfile);
    on<UpdateProfileDataEvent>(_onUpdateProfileData);
    on<ChangePasswordEvent>(_onChangePassword);
    on<ChangeThemeModeEvent>(_onChangeThemeMode);
  }

  Future<void> _onLoadProfile(
    LoadProfileEvent event,
    Emitter<ProfileState> emit,
  ) async {
    emit(const ProfileLoading());
    try {
      final user = _authRepository.currentUser;
      final cachedName = _preferencesService.getCachedUserName();
      final cachedAvatar = _preferencesService.getCachedUserAvatar();
      final currentTheme = _preferencesService.getThemeMode();

      UserModel? firestoreUser;
      if (user != null && _userRepository != null) {
        try {
          firestoreUser = await _userRepository!.getUser(user.uid);
        } catch (_) {}
      }

      final displayName = firestoreUser?.displayName ??
          user?.displayName ??
          cachedName ??
          MockData.currentUser.displayName;
      final email =
          firestoreUser?.email ?? user?.email ?? MockData.currentUser.email;
      final photoUrl = _nonEmpty(firestoreUser?.photoUrl) ??
          _nonEmpty(user?.photoURL) ??
          _nonEmpty(cachedAvatar);

      await _preferencesService.setCachedUserName(displayName);
      if (photoUrl != null) {
        await _preferencesService.setCachedUserAvatar(photoUrl);
      }

      emit(ProfileLoaded(
        displayName: displayName,
        email: email,
        photoUrl: photoUrl,
        themeMode: currentTheme,
      ));
    } catch (e) {
      emit(ProfileError('Не вдалося завантажити профіль: $e'));
    }
  }

  Future<void> _onUpdateProfileData(
    UpdateProfileDataEvent event,
    Emitter<ProfileState> emit,
  ) async {
    try {
      final normalizedPhotoUrl = _nonEmpty(event.photoUrl);
      final user = _authRepository.currentUser;
      if (user != null) {
        await _authRepository.updateProfile(
          displayName: event.displayName,
          photoURL: normalizedPhotoUrl,
        );
        if (_userRepository != null) {
          await _userRepository!.updateUserProfile(
            uid: user.uid,
            displayName: event.displayName,
            photoUrl: normalizedPhotoUrl ?? '',
          );
        }
      }
      await _preferencesService.setCachedUserName(event.displayName);
      await _preferencesService.setCachedUserAvatar(normalizedPhotoUrl);

      final currentTheme = _preferencesService.getThemeMode();
      final email = user?.email ?? MockData.currentUser.email;

      emit(const ProfileActionSuccess('Профіль успішно оновлено!'));
      emit(ProfileLoaded(
        displayName: event.displayName,
        email: email,
        photoUrl: normalizedPhotoUrl,
        themeMode: currentTheme,
      ));
    } catch (e) {
      emit(ProfileError(AuthRepository.getErrorMessage(e)));
    }
  }

  String? _nonEmpty(String? value) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return trimmed;
  }

  Future<void> _onChangePassword(
    ChangePasswordEvent event,
    Emitter<ProfileState> emit,
  ) async {
    try {
      await _authRepository.updatePassword(
        currentPassword: event.currentPassword,
        newPassword: event.newPassword,
      );
      emit(const ProfileActionSuccess('Пароль успішно змінено!'));
    } catch (e) {
      emit(ProfileError(AuthRepository.getErrorMessage(e)));
    }
  }

  Future<void> _onChangeThemeMode(
    ChangeThemeModeEvent event,
    Emitter<ProfileState> emit,
  ) async {
    await _preferencesService.setThemeMode(event.themeMode);
    final user = _authRepository.currentUser;
    if (user != null && _userRepository != null) {
      try {
        await _userRepository!.updateUserProfile(
          uid: user.uid,
          theme: event.themeMode.name,
        );
      } catch (_) {}
    }
    if (state is ProfileLoaded) {
      final current = state as ProfileLoaded;
      emit(current.copyWith(themeMode: event.themeMode));
    }
  }
}
