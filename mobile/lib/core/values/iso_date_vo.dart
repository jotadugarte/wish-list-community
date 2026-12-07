// ISO calendar date (YYYY-MM-DD) value object for events-home / wishlists.
// Traceability: [REQ-WISH-004], [REQ-WISH-007]
class IsoDateVo {
  static final RegExp _iso = RegExp(r'^\d{4}-\d{2}-\d{2}$');

  final String value;

  // [REQ-WISH-004] [REQ-WISH-007] Pre-condition: raw is YYYY-MM-DD and a real calendar day.
  // Post-condition: value is normalized ISO string.
  factory IsoDateVo(String raw) {
    final normalized = raw.trim();
    if (!_iso.hasMatch(normalized)) {
      throw ArgumentError('Pre-condition failed: ISO date required');
    }
    final parts = normalized.split('-').map(int.parse).toList();
    final parsed = DateTime.utc(parts[0], parts[1], parts[2]);
    final rebuilt =
        '${parsed.year.toString().padLeft(4, '0')}-${parsed.month.toString().padLeft(2, '0')}-${parsed.day.toString().padLeft(2, '0')}';
    if (rebuilt != normalized) {
      throw ArgumentError('Pre-condition failed: invalid calendar date');
    }
    final vo = IsoDateVo._(normalized);
    if (vo.value.isEmpty) {
      throw StateError('Post-condition failed: blank ISO date');
    }
    return vo;
  }

  const IsoDateVo._(this.value);

  @override
  String toString() => value;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is IsoDateVo && other.value == value);

  @override
  int get hashCode => value.hashCode;
}
