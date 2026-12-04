abstract class AuthEvent {
  const AuthEvent();
}

class AuthCheckRequested extends AuthEvent {
  const AuthCheckRequested();
}

class LoginSubmitted extends AuthEvent {
  final String email;
  final String password;
  final bool rememberMe;

  const LoginSubmitted({
    required this.email,
    required this.password,
    this.rememberMe = true,
  });
}

class SignUpSubmitted extends AuthEvent {
  final String email;
  final String password;
  final String displayName;

  const SignUpSubmitted({
    required this.email,
    required this.password,
    required this.displayName,
  });
}

class PasswordResetSubmitted extends AuthEvent {
  final String email;

  const PasswordResetSubmitted({required this.email});
}

class SignOutSubmitted extends AuthEvent {
  const SignOutSubmitted();
}

