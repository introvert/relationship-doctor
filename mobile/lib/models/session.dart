import 'json.dart';
import 'output.dart';

/// List item for the History screen.
class SessionSummary {
  const SessionSummary({
    required this.id,
    required this.sessionType,
    this.title,
    this.summary,
    this.personDisplayName,
    required this.status,
    this.createdAt,
  });

  final String id;
  final String sessionType;
  final String? title;
  final String? summary;
  final String? personDisplayName;
  final String status;
  final DateTime? createdAt;

  factory SessionSummary.fromJson(Json json) => SessionSummary(
        id: asStringOr(json['id'], ''),
        sessionType: asStringOr(json['session_type'], 'message'),
        title: asString(json['title']),
        summary: asString(json['summary']),
        personDisplayName: asString(json['person_display_name_snapshot']),
        status: asStringOr(json['status'], 'complete'),
        createdAt: asDate(json['created_at']),
      );
}

/// Detail returned by GET /sessions/:id.
class SessionDetail {
  const SessionDetail({
    required this.id,
    required this.sessionType,
    this.title,
    this.summary,
    this.personDisplayName,
    this.personId,
    required this.status,
    this.latestOutput,
    this.latestOutputId,
    this.createdAt,
  });

  final String id;
  final String sessionType;
  final String? title;
  final String? summary;
  final String? personDisplayName;
  final String? personId;
  final String status;
  final AnalysisOutput? latestOutput;
  final String? latestOutputId;
  final DateTime? createdAt;

  factory SessionDetail.fromJson(Json json) {
    final rawOutput = json['latest_output'] ?? json['output'];
    AnalysisOutput? output;
    if (rawOutput is Map) {
      output = AnalysisOutput.fromJson(Json.from(rawOutput));
    }
    return SessionDetail(
      id: asStringOr(json['id'], ''),
      sessionType: asStringOr(json['session_type'], 'message'),
      title: asString(json['title']),
      summary: asString(json['summary']),
      personDisplayName: asString(json['person_display_name_snapshot'] ??
          json['person_display_name']),
      personId: asString(json['person_id']),
      status: asStringOr(json['status'], 'complete'),
      latestOutput: output,
      latestOutputId: output?.id ?? asString(json['latest_output_id']),
      createdAt: asDate(json['created_at']),
    );
  }
}
