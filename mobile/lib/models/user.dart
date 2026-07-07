import 'json.dart';

class User {
  const User({required this.id, required this.email, this.name});

  final String id;
  final String email;
  final String? name;

  factory User.fromJson(Json json) => User(
        id: asStringOr(json['id'], ''),
        email: asStringOr(json['email'], ''),
        name: asString(json['name']),
      );

  Json toJson() => {'id': id, 'email': email, 'name': name};

  String get displayName =>
      (name != null && name!.trim().isNotEmpty) ? name!.trim() : email;

  User copyWith({String? name}) =>
      User(id: id, email: email, name: name ?? this.name);
}

/// Result of a successful `/auth/verify`.
class AuthSession {
  const AuthSession({
    required this.accessToken,
    required this.refreshToken,
    required this.user,
  });

  final String accessToken;
  final String refreshToken;
  final User user;

  factory AuthSession.fromJson(Json json) => AuthSession(
        accessToken: asStringOr(json['access_token'], ''),
        refreshToken: asStringOr(json['refresh_token'], ''),
        user: User.fromJson(Json.from(json['user'] as Map? ?? const {})),
      );
}
