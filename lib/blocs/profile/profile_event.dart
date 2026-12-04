import 'package:flutter/material.dart';

abstract class ProfileEvent {
  const ProfileEvent();
}

class LoadProfileEvent extends ProfileEvent {
  const LoadProfileEvent();
}

class UpdateProfileDataEvent extends ProfileEvent {
  final String displayName;
  final String? photoUrl;

  const UpdateProfileDataEvent({
    required this.displayName,
    this.photoUrl,
  });
}

class ChangePasswordEvent extends ProfileEvent {
  final String currentPassword;
  final String newPassword;

  const ChangePasswordEvent({
    required this.currentPassword,
    required this.newPassword,
  });
}

class ChangeThemeModeEvent extends ProfileEvent {
  final ThemeMode themeMode;

  const ChangeThemeModeEvent(this.themeMode);
}

