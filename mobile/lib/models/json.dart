/// Small, null-safe JSON coercion helpers shared by model `fromJson`s.
typedef Json = Map<String, dynamic>;

String? asString(dynamic v) => v == null ? null : v.toString();

String asStringOr(dynamic v, String fallback) =>
    v == null ? fallback : v.toString();

bool asBool(dynamic v, {bool fallback = false}) {
  if (v is bool) return v;
  if (v is String) return v == 'true' || v == '1';
  if (v is num) return v != 0;
  return fallback;
}

int? asInt(dynamic v) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v);
  return null;
}

double? asDouble(dynamic v) {
  if (v is double) return v;
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v);
  return null;
}

DateTime? asDate(dynamic v) {
  if (v == null) return null;
  return DateTime.tryParse(v.toString());
}

List<Json> asJsonList(dynamic v) {
  if (v is List) {
    return v.whereType<Map>().map((e) => Json.from(e)).toList();
  }
  return const [];
}
