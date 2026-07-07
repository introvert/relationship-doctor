import '../core/api_client.dart';
import '../models/json.dart';
import '../models/memory.dart';

class MemoryRepository {
  MemoryRepository(this.api);
  final ApiClient api;

  Future<List<Memory>> list() async {
    final data = await api.get('/memories');
    return _asMemoryList(data);
  }

  Future<Memory> get(String id) async {
    final data = await api.get('/memories/$id');
    return Memory.fromJson(Json.from(data as Map));
  }

  Future<Memory> update(String id, Map<String, dynamic> patch) async {
    final data = await api.patch('/memories/$id', body: patch);
    return Memory.fromJson(Json.from(data as Map));
  }

  Future<void> delete(String id) => api.delete('/memories/$id');

  Future<List<MemoryUsage>> usage(String id) async {
    final data = await api.get('/memories/$id/usage');
    if (data is List) {
      return data
          .whereType<Map>()
          .map((e) => MemoryUsage.fromJson(Json.from(e)))
          .toList();
    }
    if (data is Map && data['usages'] is List) {
      return (data['usages'] as List)
          .whereType<Map>()
          .map((e) => MemoryUsage.fromJson(Json.from(e)))
          .toList();
    }
    return const [];
  }

  Future<Memory> approveSuggestion(
    String suggestionId, {
    String? content,
    String? memoryType,
    String? sensitivity,
    String? personId,
  }) async {
    final data =
        await api.post('/memory-suggestions/$suggestionId/approve', body: {
      if (content != null) 'content': content,
      if (memoryType != null) 'memory_type': memoryType,
      if (sensitivity != null) 'sensitivity': sensitivity,
      if (personId != null) 'person_id': personId,
    });
    return Memory.fromJson(Json.from(data as Map));
  }

  Future<void> rejectSuggestion(String suggestionId) =>
      api.post('/memory-suggestions/$suggestionId/reject');

  List<Memory> _asMemoryList(dynamic data) {
    if (data is List) {
      return data
          .whereType<Map>()
          .map((e) => Memory.fromJson(Json.from(e)))
          .toList();
    }
    if (data is Map && data['items'] is List) {
      return (data['items'] as List)
          .whereType<Map>()
          .map((e) => Memory.fromJson(Json.from(e)))
          .toList();
    }
    return const [];
  }
}
