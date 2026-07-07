import '../core/api_client.dart';
import '../models/entitlements.dart';
import '../models/json.dart';
import '../models/user.dart';
import '../models/user_settings.dart';

class UserRepository {
  UserRepository(this.api);
  final ApiClient api;

  Future<User> getMe() async {
    final data = await api.get('/me');
    return User.fromJson(Json.from(data as Map));
  }

  Future<User> updateName(String name) async {
    final data = await api.patch('/me', body: {'name': name});
    return User.fromJson(Json.from(data as Map));
  }

  Future<UserSettings> getSettings() async {
    final data = await api.get('/me/settings');
    return UserSettings.fromJson(Json.from(data as Map));
  }

  Future<UserSettings> updateSettings(Map<String, dynamic> patch) async {
    final data = await api.patch('/me/settings', body: patch);
    return UserSettings.fromJson(Json.from(data as Map));
  }

  Future<Entitlements> getEntitlements() async {
    final data = await api.get('/entitlements');
    return Entitlements.fromJson(Json.from(data as Map));
  }
}
