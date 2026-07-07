import '../core/api_client.dart';
import '../models/explanation.dart';
import '../models/json.dart';
import '../models/output.dart';

class OutputRepository {
  OutputRepository(this.api);
  final ApiClient api;

  Future<AnalysisOutput> get(String outputId) async {
    final data = await api.get('/outputs/$outputId');
    return AnalysisOutput.fromJson(Json.from(data as Map));
  }

  Future<OutputExplanation> explanation(String outputId) async {
    final data = await api.get('/outputs/$outputId/explanation');
    return OutputExplanation.fromJson(Json.from(data as Map));
  }

  Future<void> markCopied(String outputId) =>
      api.post('/outputs/$outputId/copied');

  Future<void> markSelected(String outputId, {String? userEditedOutput}) =>
      api.post('/outputs/$outputId/selected', body: {
        if (userEditedOutput != null) 'user_edited_output': userEditedOutput,
      });

  Future<void> sendFeedback(
    String outputId, {
    int? rating,
    String? feedbackCategory,
    String? note,
  }) =>
      api.post('/outputs/$outputId/feedback', body: {
        if (rating != null) 'rating': rating,
        if (feedbackCategory != null) 'feedback_category': feedbackCategory,
        if (note != null && note.isNotEmpty) 'note': note,
      });
}
