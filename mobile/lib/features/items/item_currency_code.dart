// Branded ISO currency code for gift forms (mirrors backend ItemCurrency).
// Traceability: [REQ-ITEM-001]

class ItemCurrencyCode {
  static const selector = ['CRC', 'USD', 'EUR', 'MXN'];
  static final _iso = RegExp(r'^[A-Z]{3}$');

  final String code;

  const ItemCurrencyCode._(this.code);

  /// Returns null for blank/invalid; accepts any 3-letter ISO including legacy.
  static ItemCurrencyCode? tryParse(String? raw) {
    final normalized = (raw ?? '').trim().toUpperCase();
    if (!_iso.hasMatch(normalized)) return null;
    return ItemCurrencyCode._(normalized);
  }

  static List<String> optionsFor(ItemCurrencyCode? current) {
    final list = [...selector];
    final code = current?.code;
    if (code != null && !list.contains(code)) {
      list.add(code);
    }
    return list.take(8).toList(growable: false);
  }

  @override
  String toString() => code;

  @override
  bool operator ==(Object other) =>
      other is ItemCurrencyCode && other.code == code;

  @override
  int get hashCode => code.hashCode;
}
