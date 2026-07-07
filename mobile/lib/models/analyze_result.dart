import 'json.dart';
import 'memory.dart';
import 'output.dart';

/// Result of POST /sessions/:id/analyze.
class AnalyzeResult {
  const AnalyzeResult({
    required this.sessionId,
    this.outputId,
    required this.requiresGoalSelection,
    this.goalOptions = const [],
    this.output,
    this.memorySuggestion,
  });

  final String sessionId;
  final String? outputId;
  final bool requiresGoalSelection;
  final List<String> goalOptions;
  final AnalysisOutput? output;
  final MemorySuggestion? memorySuggestion;

  factory AnalyzeResult.fromJson(Json json) {
    final rawOutput = json['output'];
    final rawSuggestion = json['memory_suggestion'];
    return AnalyzeResult(
      sessionId: asStringOr(json['session_id'], ''),
      outputId: asString(json['output_id']),
      requiresGoalSelection: asBool(json['requires_goal_selection']),
      goalOptions: (json['goal_options'] is List)
          ? (json['goal_options'] as List).map((e) => e.toString()).toList()
          : const [],
      output: rawOutput is Map
          ? AnalysisOutput.fromJson(Json.from(rawOutput))
          : null,
      memorySuggestion: rawSuggestion is Map
          ? MemorySuggestion.fromJson(Json.from(rawSuggestion))
          : null,
    );
  }
}

/// Result of POST /sessions/:id/adjust.
class AdjustResult {
  const AdjustResult({required this.outputId, required this.output});

  final String outputId;
  final AnalysisOutput output;

  factory AdjustResult.fromJson(Json json) {
    final rawOutput = json['output'];
    final out = rawOutput is Map
        ? AnalysisOutput.fromJson(Json.from(rawOutput))
        : const AnalysisOutput(
            hereIsTheRead: '',
            theyMayHear: '',
            riskSummary: '',
            recommendedNextMove: 'reply',
            shouldNotSend: false,
            bestReply: '',
          );
    final id = asStringOr(json['output_id'], out.id ?? '');
    return AdjustResult(outputId: id, output: out.copyWith(id: id));
  }
}
