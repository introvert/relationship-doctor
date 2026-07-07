import 'json.dart';

class Memory {
  const Memory({
    required this.id,
    required this.content,
    required this.memoryType,
    required this.status,
    this.personId,
    this.personDisplayName,
    this.sensitivity,
    this.createdAt,
  });

  final String id;
  final String content;
  final String memoryType;
  final String status; // active | archived
  final String? personId;
  final String? personDisplayName;
  final String? sensitivity;
  final DateTime? createdAt;

  factory Memory.fromJson(Json json) => Memory(
        id: asStringOr(json['id'], ''),
        content: asStringOr(json['content'], ''),
        memoryType: asStringOr(json['memory_type'], 'fact'),
        status: asStringOr(json['status'], 'active'),
        personId: asString(json['person_id']),
        personDisplayName: asString(json['person_display_name']),
        sensitivity: asString(json['sensitivity']),
        createdAt: asDate(json['created_at']),
      );

  Json toJson() => {
        'id': id,
        'content': content,
        'memory_type': memoryType,
        'status': status,
        'person_id': personId,
        'sensitivity': sensitivity,
      };
}

class MemorySuggestion {
  const MemorySuggestion({
    required this.id,
    required this.content,
    required this.memoryType,
  });

  final String id;
  final String content;
  final String memoryType;

  factory MemorySuggestion.fromJson(Json json) => MemorySuggestion(
        id: asStringOr(json['id'], ''),
        content: asStringOr(json['content'], ''),
        memoryType: asStringOr(json['memory_type'], 'fact'),
      );
}

/// Where a memory was used, from GET /memories/:id/usage.
class MemoryUsage {
  const MemoryUsage({
    required this.sessionId,
    this.sessionTitle,
    this.usageReason,
    this.usedAt,
  });

  final String sessionId;
  final String? sessionTitle;
  final String? usageReason;
  final DateTime? usedAt;

  factory MemoryUsage.fromJson(Json json) => MemoryUsage(
        sessionId: asStringOr(json['session_id'], ''),
        sessionTitle: asString(json['session_title']),
        usageReason: asString(json['usage_reason']),
        usedAt: asDate(json['used_at']),
      );
}
