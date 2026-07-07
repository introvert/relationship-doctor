import 'json.dart';

/// GET /entitlements
class Entitlements {
  const Entitlements({
    required this.plan,
    required this.analysesRemaining,
    required this.isUnlimited,
  });

  final String plan; // free | pro | ...
  final int? analysesRemaining;
  final bool isUnlimited;

  factory Entitlements.fromJson(Json json) => Entitlements(
        plan: asStringOr(json['plan'], 'free'),
        analysesRemaining: asInt(json['analyses_remaining']),
        isUnlimited: asBool(json['is_unlimited']),
      );
}
