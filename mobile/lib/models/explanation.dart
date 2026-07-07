import 'json.dart';

class UsedMemory {
  const UsedMemory({
    required this.memoryId,
    required this.summary,
    this.usageReason,
  });

  final String memoryId;
  final String summary;
  final String? usageReason;

  factory UsedMemory.fromJson(Json json) => UsedMemory(
        memoryId: asStringOr(json['memory_id'], ''),
        summary: asStringOr(json['summary'], ''),
        usageReason: asString(json['usage_reason']),
      );
}

/// GET /outputs/:id/explanation
class OutputExplanation {
  const OutputExplanation({
    required this.usedMemories,
    this.recommendedNextMove,
    this.stakesLevel,
  });

  final List<UsedMemory> usedMemories;
  final String? recommendedNextMove;
  final String? stakesLevel;

  factory OutputExplanation.fromJson(Json json) => OutputExplanation(
        usedMemories:
            asJsonList(json['used_memories']).map(UsedMemory.fromJson).toList(),
        recommendedNextMove: asString(json['recommended_next_move']),
        stakesLevel: asString(json['stakes_level']),
      );
}
