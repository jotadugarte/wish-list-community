// Wishlist item models for Sprint 4.
// Traceability: [REQ-ITEM-001], [REQ-ITEM-003], [REQ-ITEM-005]
class ItemLinkModel {
  final int? id;
  final String url;
  final int position;

  const ItemLinkModel({this.id, required this.url, this.position = 0});

  factory ItemLinkModel.fromJson(Map<String, dynamic> json) {
    return ItemLinkModel(
      id: json['id'] as int?,
      url: json['url'] as String? ?? '',
      position: json['position'] as int? ?? 0,
    );
  }
}

class ItemImageModel {
  final int id;
  final String? contentType;
  final int? byteSize;
  final String? url;

  const ItemImageModel({
    required this.id,
    this.contentType,
    this.byteSize,
    this.url,
  });

  factory ItemImageModel.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    if (rawId is! int) {
      throw ArgumentError('Pre-condition failed: image id must be int');
    }
    return ItemImageModel(
      id: rawId,
      contentType: json['content_type'] as String?,
      byteSize: json['byte_size'] as int?,
      url: json['url'] as String?,
    );
  }
}

class WishlistItem {
  final int id;
  final int wishlistId;
  final String title;
  final String? specifications;
  final String priority;
  final int? priceCents;
  final String? currency;
  final int position;
  final List<ItemLinkModel> links;
  final List<ItemImageModel> images;
  final String? availability;
  final String? groupCoGiftLabelKey;
  final bool receivedGift;
  final int? pendingConfirmGiftId;

  const WishlistItem({
    required this.id,
    required this.wishlistId,
    required this.title,
    required this.priority,
    required this.position,
    this.specifications,
    this.priceCents,
    this.currency,
    this.links = const [],
    this.images = const [],
    this.availability,
    this.groupCoGiftLabelKey,
    this.receivedGift = false,
    this.pendingConfirmGiftId,
  });


  factory WishlistItem.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    if (rawId is! int) {
      throw ArgumentError('Pre-condition failed: item id must be int');
    }
    final linksJson = json['links'] as List<dynamic>? ?? const [];
    final imagesJson = json['images'] as List<dynamic>? ?? const [];
    return WishlistItem(
      id: rawId,
      wishlistId: json['wishlist_id'] as int? ?? 0,
      title: json['title'] as String? ?? '',
      specifications: json['specifications'] as String?,
      priority: json['priority'] as String? ?? 'medium',
      priceCents: json['price_cents'] as int?,
      currency: json['currency'] as String?,
      position: json['position'] as int? ?? 0,
      links: linksJson
          .whereType<Map<String, dynamic>>()
          .map(ItemLinkModel.fromJson)
          .toList(growable: false),
      images: imagesJson
          .whereType<Map<String, dynamic>>()
          .map(ItemImageModel.fromJson)
          .toList(growable: false),
      availability: json['availability'] as String?,
      groupCoGiftLabelKey: json['group_co_gift_label_key'] as String?,
      receivedGift: json['received_gift'] == true,
      pendingConfirmGiftId: json['pending_confirm_gift_id'] as int?,
    );
  }
}


class LinkPreview {
  final String title;
  final String storeName;
  final String imageUrl;
  final String sourceUrl;
  final int? suggestedPriceCents;
  final String? suggestedCurrency;
  final String? error;

  const LinkPreview({
    required this.title,
    required this.imageUrl,
    required this.sourceUrl,
    this.storeName = '',
    this.suggestedPriceCents,
    this.suggestedCurrency,
    this.error,
  });

  // [REQ-ITEM-006] Best-effort suggested money from link preview payload.
  factory LinkPreview.fromJson(Map<String, dynamic> json) {
    final rawCurrency = (json['suggested_currency'] as String?)?.trim();
    final rawError = (json['error'] as String?)?.trim();
    return LinkPreview(
      title: json['title'] as String? ?? '',
      storeName: json['store_name'] as String? ?? '',
      imageUrl: json['image_url'] as String? ?? '',
      sourceUrl: json['source_url'] as String? ?? '',
      suggestedPriceCents: _readOptionalInt(json['suggested_price_cents']),
      suggestedCurrency: (rawCurrency == null || rawCurrency.isEmpty)
          ? null
          : rawCurrency,
      error: (rawError == null || rawError.isEmpty) ? null : rawError,
    );
  }

  bool get isEmptyPreview =>
      title.trim().isEmpty &&
      imageUrl.trim().isEmpty &&
      storeName.trim().isEmpty &&
      suggestedPriceCents == null;

  static int? _readOptionalInt(Object? raw) {
    if (raw == null) return null;
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    return int.tryParse(raw.toString());
  }
}
