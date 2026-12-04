import 'package:firebase_auth/firebase_auth.dart';

abstract class AuthState {
  const AuthState();
}

class AuthInitial extends AuthState {
  const AuthInitial();
}

class AuthLoading extends AuthState {
  const AuthLoading();
}

class Authenticated extends AuthState {
  final User? user;
  final String email;
  final String displayName;

  const Authenticated({
    this.user,
    required this.email,
    required this.displayName,
  });
}

class Unauthenticated extends AuthState {
  final String? savedEmail;

  const Unauthenticated({this.savedEmail});
}

class AuthFailure extends AuthState {
  final String message;

  const AuthFailure(this.message);
}

class PasswordResetSent extends AuthState {
  final String email;

  const PasswordResetSent(this.email);
}

