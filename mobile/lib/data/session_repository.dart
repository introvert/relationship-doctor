import 'package:dio/dio.dart';

import '../core/api_client.dart';
import '../core/config.dart';
import '../models/analyze_result.dart';
import '../models/json.dart';
import '../models/outcome.dart';
import '../models/session.dart';

class SessionRepository {
  SessionRepository(this.api);
  final ApiClient api;

  /// Creates a session and returns its id.
  Future<String> create({
    String sessionType = 'message',
    String? personId,
    String? memoryMode,
    String? inputLanguage,
    String? outputLanguage,
  }) async {
    final data = await api.post('/sessions', body: {
      'session_type': sessionType,
      'source': AppConfig.sessionSource,
      if (personId != null) 'person_id': personId,
      if (memoryMode != null) 'memory_mode': memoryMode,
      if (inputLanguage != null) 'input_language': inputLanguage,
      if (outputLanguage != null) 'output_language': outputLanguage,
    });
    return asStringOr((data as Map)['id'], '');
  }

  Future<List<SessionSummary>> list() async {
    final data = await api.get('/sessions');
    final items = _extractList(data);
    return items.map(SessionSummary.fromJson).toList();
  }

  Future<SessionDetail> get(String id) async {
    final data = await api.get('/sessions/$id');
    return SessionDetail.fromJson(Json.from(data as Map));
  }

  Future<void> delete(String id) => api.delete('/sessions/$id');

  Future<void> setGoal(String sessionId, String goal) =>
      api.post('/sessions/$sessionId/goal', body: {'selected_goal': goal});

  Future<void> complete(String sessionId) =>
      api.post('/sessions/$sessionId/complete');

  /// Adds a text input, returns the input id.
  Future<String> addTextInput(
    String sessionId,
    String rawText, {
    String? retentionPolicy,
  }) async {
    final data = await api.post('/sessions/$sessionId/inputs/text', body: {
      'raw_text': rawText,
      if (retentionPolicy != null) 'retention_policy': retentionPolicy,
    });
    return asStringOr((data as Map)['input_id'], '');
  }

  /// Uploads a screenshot for OCR. Returns (input_id, ocr_status).
  Future<Map<String, dynamic>> addScreenshot(
    String sessionId,
    String filePath,
  ) async {
    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(filePath),
    });
    final data =
        await api.postMultipart('/sessions/$sessionId/inputs/screenshot', formData);
    return Json.from(data as Map);
  }

  Future<AnalyzeResult> analyze(
    String sessionId, {
    bool? forceGoalSelector,
    String? selectedGoal,
  }) async {
    final data = await api.post('/sessions/$sessionId/analyze', body: {
      if (forceGoalSelector != null) 'force_goal_selector': forceGoalSelector,
      if (selectedGoal != null) 'selected_goal': selectedGoal,
    });
    return AnalyzeResult.fromJson(Json.from(data as Map));
  }

  Future<AdjustResult> adjust(
    String sessionId, {
    required String baseOutputId,
    required String adjustmentType,
  }) async {
    final data = await api.post('/sessions/$sessionId/adjust', body: {
      'base_output_id': baseOutputId,
      'adjustment_type': adjustmentType,
    });
    return AdjustResult.fromJson(Json.from(data as Map));
  }

  Future<Outcome?> getOutcome(String sessionId) async {
    final data = await api.get('/sessions/$sessionId/outcome');
    if (data is Map) return Outcome.fromJson(Json.from(data));
    return null;
  }

  Future<void> saveOutcome(String sessionId, Outcome outcome) =>
      api.post('/sessions/$sessionId/outcome', body: outcome.toJson());

  List<Json> _extractList(dynamic data) {
    if (data is List) {
      return data.whereType<Map>().map((e) => Json.from(e)).toList();
    }
    if (data is Map) {
      final items = data['items'] ?? data['results'] ?? data['sessions'];
      if (items is List) {
        return items.whereType<Map>().map((e) => Json.from(e)).toList();
      }
    }
    return const [];
  }
}
