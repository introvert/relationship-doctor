import 'json.dart';

class Person {
  const Person({
    required this.id,
    required this.displayName,
    required this.relationshipCategory,
    this.relationshipLabel,
    this.notes,
    this.isArchived = false,
  });

  final String id;
  final String displayName;
  final String relationshipCategory;
  final String? relationshipLabel;
  final String? notes;
  final bool isArchived;

  factory Person.fromJson(Json json) => Person(
        id: asStringOr(json['id'], ''),
        displayName: asStringOr(json['display_name'], 'Unknown'),
        relationshipCategory:
            asStringOr(json['relationship_category'], 'other'),
        relationshipLabel: asString(json['relationship_label']),
        notes: asString(json['notes']),
        isArchived: asBool(json['is_archived']),
      );

  Json toJson() => {
        'id': id,
        'display_name': displayName,
        'relationship_category': relationshipCategory,
        'relationship_label': relationshipLabel,
        'notes': notes,
        'is_archived': isArchived,
      };
}
