/// Enum <-> friendly-label helpers matching the backend contract.
///
/// These keep the raw wire values (snake_case strings) separate from the
/// human-facing copy shown in the UI.
class RelationshipCategory {
  const RelationshipCategory._();

  static const values = <String>[
    'romantic_partner',
    'family',
    'parent_child',
    'friend',
    'roommate',
    'boss',
    'employee',
    'cofounder',
    'client',
    'ex',
    'other',
  ];

  static const _labels = <String, String>{
    'romantic_partner': 'Romantic partner',
    'family': 'Family',
    'parent_child': 'Parent / child',
    'friend': 'Friend',
    'roommate': 'Roommate',
    'boss': 'Boss',
    'employee': 'Employee',
    'cofounder': 'Co-founder',
    'client': 'Client',
    'ex': 'Ex',
    'other': 'Other',
  };

  static String label(String value) => _labels[value] ?? _titleize(value);
}

class Goal {
  const Goal._();

  static const values = <String>[
    'de_escalate',
    'get_clarity',
    'repair',
    'hold_boundary',
    'say_no',
    'take_accountability',
    'end_conversation',
  ];

  static const _labels = <String, String>{
    'de_escalate': 'De-escalate',
    'get_clarity': 'Get clarity',
    'repair': 'Repair',
    'hold_boundary': 'Hold a boundary',
    'say_no': 'Say no',
    'take_accountability': 'Take accountability',
    'end_conversation': 'End the conversation',
  };

  static String label(String value) => _labels[value] ?? _titleize(value);
}

class NextMove {
  const NextMove._();

  static const _labels = <String, String>{
    'reply': 'Reply',
    'pause': 'Pause',
    'clarify': 'Clarify',
    'apologize': 'Apologize',
    'set_boundary': 'Set a boundary',
    'de_escalate': 'De-escalate',
    'ask_accountability': 'Ask for accountability',
    'move_to_live_conversation': 'Move to a live conversation',
    'document': 'Document it',
    'do_not_engage': 'Do not engage',
    'seek_support': 'Seek support',
  };

  static const _descriptions = <String, String>{
    'reply': 'Sending a considered reply is the right move here.',
    'pause': 'Give it time before responding — the pause is doing work.',
    'clarify': 'Ask a clarifying question before assuming intent.',
    'apologize': 'A clean, specific apology will land best.',
    'set_boundary': 'Name your limit calmly and hold it.',
    'de_escalate': 'Lower the temperature before anything else.',
    'ask_accountability': 'Invite them to own their part.',
    'move_to_live_conversation': 'This is better said out loud, not typed.',
    'document': 'Keep a record — clarity now protects you later.',
    'do_not_engage': 'The strongest reply may be no reply.',
    'seek_support': 'Loop in someone you trust before responding.',
  };

  static String label(String value) => _labels[value] ?? _titleize(value);
  static String description(String value) =>
      _descriptions[value] ?? 'A considered next step.';
}

class OutcomeStatus {
  const OutcomeStatus._();

  static const values = <String>[
    'better_than_expected',
    'okay',
    'worse',
    'did_not_send',
    'still_pending',
  ];

  static const _labels = <String, String>{
    'better_than_expected': 'Better than expected',
    'okay': 'Okay',
    'worse': 'Worse',
    'did_not_send': 'Didn\'t send',
    'still_pending': 'Still pending',
  };

  static String label(String value) => _labels[value] ?? _titleize(value);
}

class AdjustmentType {
  const AdjustmentType._();

  /// Ordered for the adjustment pill row (primary options first).
  static const values = <String>[
    'de_escalate',
    'hold_boundary',
    'take_accountability',
    'make_warmer',
    'make_shorter',
    'make_professional',
    'make_affectionate',
    'make_more_direct',
    'stop_over_explaining',
    'say_no_clearly',
  ];

  static const _labels = <String, String>{
    'de_escalate': 'De-escalate',
    'hold_boundary': 'Hold boundary',
    'take_accountability': 'Take accountability',
    'make_warmer': 'Make warmer',
    'make_shorter': 'Make shorter',
    'make_professional': 'Make professional',
    'make_affectionate': 'Make affectionate',
    'make_more_direct': 'More direct',
    'stop_over_explaining': 'Stop over-explaining',
    'say_no_clearly': 'Say no clearly',
  };

  static String label(String value) => _labels[value] ?? _titleize(value);
}

class MemoryMode {
  const MemoryMode._();

  static const values = <String>['auto', 'ask', 'off'];

  static const _labels = <String, String>{
    'auto': 'Automatic',
    'ask': 'Ask each time',
    'off': 'Off',
  };

  static String label(String value) => _labels[value] ?? _titleize(value);
}

String _titleize(String snake) {
  if (snake.isEmpty) return snake;
  return snake
      .split('_')
      .map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}')
      .join(' ');
}
