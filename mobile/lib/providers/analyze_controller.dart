import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api_exception.dart';
import '../models/analyze_result.dart';
import '../models/memory.dart';
import '../models/output.dart';
import 'core_providers.dart';
import 'data_providers.dart';

enum AnalyzePhase { idle, working, needsGoal, ready, error }

/// A single displayed output plus the id needed for copy/select/adjust calls.
class OutputEntry {
  const OutputEntry({
    required this.output,
    required this.outputId,
    this.label,
  });

  final AnalysisOutput output;
  final String outputId;

  /// Human label for the compare history (e.g. "Original", "De-escalate").
  final String? label;
}

class AnalyzeState {
  const AnalyzeState({
    required this.phase,
    this.sessionId,
    this.personId,
    this.current,
    this.history = const [],
    this.goalOptions = const [],
    this.memorySuggestion,
    this.memoryHandled = false,
    this.errorMessage,
    this.adjusting = false,
  });

  final AnalyzePhase phase;
  final String? sessionId;
  final String? personId;
  final OutputEntry? current;

  /// Previous outputs (most recent first) so the user can compare.
  final List<OutputEntry> history;
  final List<String> goalOptions;
  final MemorySuggestion? memorySuggestion;
  final bool memoryHandled;
  final String? errorMessage;

  /// True while an adjustment call is in flight (keeps the current output on
  /// screen with an inline spinner rather than a full-screen loader).
  final bool adjusting;

  AnalyzeState copyWith({
    AnalyzePhase? phase,
    String? sessionId,
    String? personId,
    OutputEntry? current,
    List<OutputEntry>? history,
    List<String>? goalOptions,
    MemorySuggestion? memorySuggestion,
    bool clearMemorySuggestion = false,
    bool? memoryHandled,
    String? errorMessage,
    bool clearError = false,
    bool? adjusting,
  }) =>
      AnalyzeState(
        phase: phase ?? this.phase,
        sessionId: sessionId ?? this.sessionId,
        personId: personId ?? this.personId,
        current: current ?? this.current,
        history: history ?? this.history,
        goalOptions: goalOptions ?? this.goalOptions,
        memorySuggestion: clearMemorySuggestion
            ? null
            : (memorySuggestion ?? this.memorySuggestion),
        memoryHandled: memoryHandled ?? this.memoryHandled,
        errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
        adjusting: adjusting ?? this.adjusting,
      );

  static const idle = AnalyzeState(phase: AnalyzePhase.idle);
}

class AnalyzeController extends StateNotifier<AnalyzeState> {
  AnalyzeController(this.ref) : super(AnalyzeState.idle);

  final Ref ref;

  void reset() => state = AnalyzeState.idle;

  /// Full flow for a pasted message.
  Future<void> analyzeText(String rawText, {String? personId}) async {
    if (rawText.trim().isEmpty) return;
    state = AnalyzeState(phase: AnalyzePhase.working, personId: personId);
    try {
      final sessions = ref.read(sessionRepositoryProvider);
      final sessionId = await sessions.create(personId: personId);
      await sessions.addTextInput(sessionId, rawText.trim());
      state = state.copyWith(sessionId: sessionId);
      final result = await sessions.analyze(sessionId);
      _applyAnalyzeResult(result, sessionId: sessionId);
    } on ApiException catch (e) {
      state = state.copyWith(phase: AnalyzePhase.error, errorMessage: e.message);
    }
  }

  /// Full flow for a screenshot upload.
  Future<void> analyzeScreenshot(String filePath, {String? personId}) async {
    state = AnalyzeState(phase: AnalyzePhase.working, personId: personId);
    try {
      final sessions = ref.read(sessionRepositoryProvider);
      final sessionId = await sessions.create(personId: personId);
      await sessions.addScreenshot(sessionId, filePath);
      state = state.copyWith(sessionId: sessionId);
      final result = await sessions.analyze(sessionId);
      _applyAnalyzeResult(result, sessionId: sessionId);
    } on ApiException catch (e) {
      state = state.copyWith(phase: AnalyzePhase.error, errorMessage: e.message);
    }
  }

  /// Re-run analysis after the user picks a goal in the selector.
  Future<void> selectGoal(String goal) async {
    final sessionId = state.sessionId;
    if (sessionId == null) return;
    state = state.copyWith(phase: AnalyzePhase.working, clearError: true);
    try {
      final result = await ref
          .read(sessionRepositoryProvider)
          .analyze(sessionId, selectedGoal: goal);
      _applyAnalyzeResult(result, sessionId: sessionId);
    } on ApiException catch (e) {
      state = state.copyWith(phase: AnalyzePhase.error, errorMessage: e.message);
    }
  }

  /// Apply an adjustment; keeps the previous output in [history] for compare.
  Future<void> adjust(String adjustmentType, String label) async {
    final sessionId = state.sessionId;
    final base = state.current;
    if (sessionId == null || base == null) return;
    state = state.copyWith(adjusting: true, clearError: true);
    try {
      final result = await ref.read(sessionRepositoryProvider).adjust(
            sessionId,
            baseOutputId: base.outputId,
            adjustmentType: adjustmentType,
          );
      final newEntry = OutputEntry(
        output: result.output,
        outputId: result.outputId,
        label: label,
      );
      state = state.copyWith(
        current: newEntry,
        history: [base, ...state.history],
        adjusting: false,
      );
    } on ApiException catch (e) {
      state = state.copyWith(adjusting: false, errorMessage: e.message);
    }
  }

  /// Restore a previous output from the compare history to the foreground.
  void restore(OutputEntry entry) {
    if (state.current == null) return;
    final rest = state.history.where((e) => e != entry).toList();
    state = state.copyWith(
      current: entry,
      history: [state.current!, ...rest],
    );
  }

  /// Load an existing session (from History) into the output screen.
  Future<void> loadSession(String sessionId) async {
    state = const AnalyzeState(phase: AnalyzePhase.working);
    try {
      final detail = await ref.read(sessionRepositoryProvider).get(sessionId);
      final output = detail.latestOutput;
      final outputId = detail.latestOutputId ?? output?.id;
      if (output == null || outputId == null) {
        state = state.copyWith(
          phase: AnalyzePhase.error,
          errorMessage: 'This session has no analysis yet.',
        );
        return;
      }
      state = AnalyzeState(
        phase: AnalyzePhase.ready,
        sessionId: sessionId,
        personId: detail.personId,
        current: OutputEntry(
          output: output,
          outputId: outputId,
          label: 'Saved',
        ),
      );
    } on ApiException catch (e) {
      state = state.copyWith(phase: AnalyzePhase.error, errorMessage: e.message);
    }
  }

  void dismissMemorySuggestion() =>
      state = state.copyWith(memoryHandled: true, clearMemorySuggestion: true);

  void _applyAnalyzeResult(AnalyzeResult result, {required String sessionId}) {
    if (result.requiresGoalSelection) {
      state = state.copyWith(
        phase: AnalyzePhase.needsGoal,
        sessionId: sessionId,
        goalOptions: result.goalOptions,
      );
      return;
    }
    final output = result.output;
    final outputId = result.outputId ?? output?.id;
    if (output == null || outputId == null) {
      state = state.copyWith(
        phase: AnalyzePhase.error,
        errorMessage: 'The analysis came back empty. Please try again.',
      );
      return;
    }
    // Refresh derived lists that may now include a new session/memory.
    ref.invalidate(historyProvider);
    state = AnalyzeState(
      phase: AnalyzePhase.ready,
      sessionId: sessionId,
      personId: state.personId,
      current: OutputEntry(
        output: output,
        outputId: outputId,
        label: 'Original',
      ),
      memorySuggestion: result.memorySuggestion,
    );
  }
}

final analyzeControllerProvider =
    StateNotifierProvider<AnalyzeController, AnalyzeState>(
        (ref) => AnalyzeController(ref));
