import 'package:flutter/material.dart';

abstract class ProfileState {
  const ProfileState();
}

class ProfileInitial extends ProfileState {
  const ProfileInitial();
}

class ProfileLoading extends ProfileState {
  const ProfileLoading();
}

class ProfileLoaded extends ProfileState {
  final String displayName;
  final String email;
  final String? photoUrl;
  final ThemeMode themeMode;

  const ProfileLoaded({
    required this.displayName,
    required this.email,
    this.photoUrl,
    required this.themeMode,
  });

  ProfileLoaded copyWith({
    String? displayName,
    String? email,
    String? photoUrl,
    ThemeMode? themeMode,
    bool clearPhoto = false,
  }) {
    return ProfileLoaded(
      displayName: displayName ?? this.displayName,
      email: email ?? this.email,
      photoUrl: clearPhoto ? null : (photoUrl ?? this.photoUrl),
      themeMode: themeMode ?? this.themeMode,
    );
  }
}

class ProfileActionSuccess extends ProfileState {
  final String message;

  const ProfileActionSuccess(this.message);
}

class ProfileError extends ProfileState {
  final String message;

  const ProfileError(this.message);
}

