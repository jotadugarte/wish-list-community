// Closed pastel surface key for events-home cards.
// Traceability: [REQ-WISH-007]
enum PastelKey {
  cream,
  rose,
  lavender,
  mint;

  static const int maxCards = 100;

  // [REQ-WISH-007] Pre-condition: raw is one of the allowed pastel keys.
  factory PastelKey.parse(String? raw) {
    final key = (raw ?? 'cream').trim().toLowerCase();
    for (final value in PastelKey.values) {
      if (value.name == key) return value;
    }
    throw ArgumentError('Pre-condition failed: unknown pastel key');
  }
}
