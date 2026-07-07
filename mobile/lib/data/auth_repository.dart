import '../core/api_client.dart';
import '../core/token_store.dart';
import '../models/json.dart';
import '../models/user.dart';

class AuthRepository {
  AuthRepository({required this.api, required this.tokenStore});

  final ApiClient api;
  final TokenStore tokenStore;

  /// Requests a magic link. In dev the backend returns the token directly.
  Future<String?> requestMagicLink(String email) async {
    final data = await api.post('/auth/magic-link', body: {'email': email});
    if (data is Map) {
      return asString(data['magic_token']);
    }
    return null;
  }

  Future<AuthSession> verify({
    required String email,
    required String magicToken,
  }) async {
    final data = await api.post(
      '/auth/verify',
      body: {'email': email, 'magic_token': magicToken},
    );
    final session = AuthSession.fromJson(Json.from(data as Map));
    await tokenStore.saveTokens(
      accessToken: session.accessToken,
      refreshToken: session.refreshToken,
    );
    return session;
  }

  Future<void> signOut() => tokenStore.clear();

  Future<bool> hasSession() async {
    final token = await tokenStore.readAccessToken();
    return token != null && token.isNotEmpty;
  }
}
