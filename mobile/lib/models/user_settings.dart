import 'json.dart';

class UserSettings {
  const UserSettings({
    required this.defaultMemoryMode,
    required this.sensitiveMemoryDefault,
    required this.analyticsEnabled,
    required this.trainingEnabled,
  });

  final String defaultMemoryMode; // auto | ask | off
  final bool sensitiveMemoryDefault;
  final bool analyticsEnabled;
  final bool trainingEnabled;

  factory UserSettings.fromJson(Json json) => UserSettings(
        defaultMemoryMode: asStringOr(json['default_memory_mode'], 'ask'),
        sensitiveMemoryDefault: asBool(json['sensitive_memory_default']),
        analyticsEnabled: asBool(json['analytics_enabled'], fallback: true),
        trainingEnabled: asBool(json['training_enabled'], fallback: false),
      );

  Json toJson() => {
        'default_memory_mode': defaultMemoryMode,
        'sensitive_memory_default': sensitiveMemoryDefault,
        'analytics_enabled': analyticsEnabled,
        'training_enabled': trainingEnabled,
      };

  UserSettings copyWith({
    String? defaultMemoryMode,
    bool? sensitiveMemoryDefault,
    bool? analyticsEnabled,
    bool? trainingEnabled,
  }) =>
      UserSettings(
        defaultMemoryMode: defaultMemoryMode ?? this.defaultMemoryMode,
        sensitiveMemoryDefault:
            sensitiveMemoryDefault ?? this.sensitiveMemoryDefault,
        analyticsEnabled: analyticsEnabled ?? this.analyticsEnabled,
        trainingEnabled: trainingEnabled ?? this.trainingEnabled,
      );
}
