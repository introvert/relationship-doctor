import '../core/api_client.dart';
import '../models/json.dart';
import '../models/memory.dart';
import '../models/person.dart';

class PeopleRepository {
  PeopleRepository(this.api);
  final ApiClient api;

  Future<List<Person>> list() async {
    final data = await api.get('/people');
    return _asPersonList(data);
  }

  Future<Person> get(String id) async {
    final data = await api.get('/people/$id');
    return Person.fromJson(Json.from(data as Map));
  }

  Future<Person> create({
    required String displayName,
    required String relationshipCategory,
    String? relationshipLabel,
    String? notes,
  }) async {
    final data = await api.post('/people', body: {
      'display_name': displayName,
      'relationship_category': relationshipCategory,
      if (relationshipLabel != null && relationshipLabel.isNotEmpty)
        'relationship_label': relationshipLabel,
      if (notes != null && notes.isNotEmpty) 'notes': notes,
    });
    return Person.fromJson(Json.from(data as Map));
  }

  Future<Person> update(String id, Map<String, dynamic> patch) async {
    final data = await api.patch('/people/$id', body: patch);
    return Person.fromJson(Json.from(data as Map));
  }

  Future<void> delete(String id) => api.delete('/people/$id');

  Future<List<Memory>> memories(String id) async {
    final data = await api.get('/people/$id/memories');
    if (data is List) {
      return data
          .whereType<Map>()
          .map((e) => Memory.fromJson(Json.from(e)))
          .toList();
    }
    return const [];
  }

  List<Person> _asPersonList(dynamic data) {
    if (data is List) {
      return data
          .whereType<Map>()
          .map((e) => Person.fromJson(Json.from(e)))
          .toList();
    }
    return const [];
  }
}
