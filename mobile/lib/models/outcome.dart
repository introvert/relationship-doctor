import 'json.dart';

/// GET/POST /sessions/:id/outcome
class Outcome {
  const Outcome({
    this.outputId,
    required this.outcomeStatus,
    this.userRating,
    this.userNote,
    this.didSend,
    this.didModifyBeforeSending,
    this.confidenceBefore,
    this.confidenceAfter,
    this.emotionalStateBefore,
    this.emotionalStateAfter,
  });

  final String? outputId;
  final String outcomeStatus;
  final int? userRating;
  final String? userNote;
  final bool? didSend;
  final bool? didModifyBeforeSending;
  final int? confidenceBefore;
  final int? confidenceAfter;
  final String? emotionalStateBefore;
  final String? emotionalStateAfter;

  factory Outcome.fromJson(Json json) => Outcome(
        outputId: asString(json['output_id']),
        outcomeStatus: asStringOr(json['outcome_status'], 'still_pending'),
        userRating: asInt(json['user_rating']),
        userNote: asString(json['user_note']),
        didSend: json['did_send'] == null ? null : asBool(json['did_send']),
        didModifyBeforeSending: json['did_modify_before_sending'] == null
            ? null
            : asBool(json['did_modify_before_sending']),
        confidenceBefore: asInt(json['confidence_before']),
        confidenceAfter: asInt(json['confidence_after']),
        emotionalStateBefore: asString(json['emotional_state_before']),
        emotionalStateAfter: asString(json['emotional_state_after']),
      );

  Json toJson() {
    final map = <String, dynamic>{
      'outcome_status': outcomeStatus,
      if (outputId != null) 'output_id': outputId,
      if (userRating != null) 'user_rating': userRating,
      if (userNote != null && userNote!.isNotEmpty) 'user_note': userNote,
      if (didSend != null) 'did_send': didSend,
      if (didModifyBeforeSending != null)
        'did_modify_before_sending': didModifyBeforeSending,
      if (confidenceBefore != null) 'confidence_before': confidenceBefore,
      if (confidenceAfter != null) 'confidence_after': confidenceAfter,
      if (emotionalStateBefore != null)
        'emotional_state_before': emotionalStateBefore,
      if (emotionalStateAfter != null)
        'emotional_state_after': emotionalStateAfter,
    };
    return map;
  }
}
