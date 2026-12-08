// Costa Rica local date display (day/month/year). ISO remains the wire format.
// Traceability: [REQ-WISH-004], [REQ-USER-002]
class CrDateFormat {
  static String format(DateTime date) {
    final dd = date.day.toString().padLeft(2, '0');
    final mm = date.month.toString().padLeft(2, '0');
    return '$dd/$mm/${date.year}';
  }

  static String? formatIso(String? isoDate) {
    if (isoDate == null || isoDate.isEmpty) return null;
    final parts = isoDate.split('-');
    if (parts.length != 3) return isoDate;
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final day = int.tryParse(parts[2]);
    if (year == null || month == null || day == null) return isoDate;
    return format(DateTime(year, month, day));
  }
}
