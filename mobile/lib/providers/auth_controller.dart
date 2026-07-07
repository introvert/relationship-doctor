import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api_exception.dart';
import '../models/user.dart';
import 'core_providers.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

class AuthState {
  const AuthState({required this.status, this.user});

  final AuthStatus status;
  final User? user;

  bool get isAuthenticated => status == AuthStatus.authenticated;

  AuthState copyWith({AuthStatus? status, User? user, bool clearUser = false}) =>
      AuthState(
        status: status ?? this.status,
        user: clearUser ? null : (user ?? this.user),
      );

  static const unknown = AuthState(status: AuthStatus.unknown);
}

class AuthController extends StateNotifier<AuthState> {
  AuthController(this.ref) : super(AuthState.unknown) {
    _bootstrap();
  }

  final Ref ref;

  Future<void> _bootstrap() async {
    final repo = ref.read(authRepositoryProvider);
    final hasSession = await repo.hasSession();
    if (!hasSession) {
      state = const AuthState(status: AuthStatus.unauthenticated);
      return;
    }
    try {
      final user = await ref.read(userRepositoryProvider).getMe();
      state = AuthState(status: AuthStatus.authenticated, user: user);
    } on ApiException {
      // Token invalid / expired and refresh failed.
      await repo.signOut();
      state = const AuthState(status: AuthStatus.unauthenticated);
    }
  }

  /// Requests a magic link, returning the dev token if present.
  Future<String?> requestMagicLink(String email) =>
      ref.read(authRepositoryProvider).requestMagicLink(email.trim());

  Future<void> verify({required String email, required String magicToken}) async {
    final session = await ref.read(authRepositoryProvider).verify(
          email: email.trim(),
          magicToken: magicToken.trim(),
        );
    state = AuthState(status: AuthStatus.authenticated, user: session.user);
  }

  void setUser(User user) => state = state.copyWith(user: user);

  Future<void> signOut() async {
    await ref.read(authRepositoryProvider).signOut();
    state = const AuthState(status: AuthStatus.unauthenticated);
  }
}

final authControllerProvider =
    StateNotifierProvider<AuthController, AuthState>((ref) => AuthController(ref));
