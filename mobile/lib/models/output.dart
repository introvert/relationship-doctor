import 'json.dart';

class OutputVariant {
  const OutputVariant({required this.type, required this.content});

  final String type;
  final String content;

  factory OutputVariant.fromJson(Json json) => OutputVariant(
        type: asStringOr(json['type'], 'variant'),
        content: asStringOr(json['content'], ''),
      );
}

/// The signature analysis output rendered on the Output screen.
class AnalysisOutput {
  const AnalysisOutput({
    this.id,
    required this.hereIsTheRead,
    required this.theyMayHear,
    required this.riskSummary,
    required this.recommendedNextMove,
    required this.shouldNotSend,
    this.doNotSendReason,
    required this.bestReply,
    this.pushbackReply,
    this.variants = const [],
  });

  /// Present when the output was fetched by id (adjust / GET /outputs/:id).
  final String? id;
  final String hereIsTheRead;
  final String theyMayHear;
  final String riskSummary;
  final String recommendedNextMove;
  final bool shouldNotSend;
  final String? doNotSendReason;
  final String bestReply;
  final String? pushbackReply;
  final List<OutputVariant> variants;

  factory AnalysisOutput.fromJson(Json json) => AnalysisOutput(
        id: asString(json['id']),
        // Support both `here_is_the_read` and `user_is_trying_to_say` naming.
        hereIsTheRead: asStringOr(
          json['here_is_the_read'] ?? json['user_is_trying_to_say'],
          '',
        ),
        theyMayHear: asStringOr(json['they_may_hear'], ''),
        riskSummary: asStringOr(json['risk_summary'], ''),
        recommendedNextMove:
            asStringOr(json['recommended_next_move'], 'reply'),
        shouldNotSend: asBool(json['should_not_send']),
        doNotSendReason: asString(json['do_not_send_reason']),
        bestReply: asStringOr(json['best_reply'], ''),
        pushbackReply: asString(json['pushback_reply']),
        variants: asJsonList(json['variants'])
            .map(OutputVariant.fromJson)
            .toList(),
      );

  AnalysisOutput copyWith({String? id}) => AnalysisOutput(
        id: id ?? this.id,
        hereIsTheRead: hereIsTheRead,
        theyMayHear: theyMayHear,
        riskSummary: riskSummary,
        recommendedNextMove: recommendedNextMove,
        shouldNotSend: shouldNotSend,
        doNotSendReason: doNotSendReason,
        bestReply: bestReply,
        pushbackReply: pushbackReply,
        variants: variants,
      );
}
