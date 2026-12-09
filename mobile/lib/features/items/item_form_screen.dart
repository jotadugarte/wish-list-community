import 'package:flutter/material.dart';
import 'package:wish_list_mobile/core/i18n/app_strings.dart';
import 'package:wish_list_mobile/core/network/api_client.dart';
import 'package:wish_list_mobile/core/theme/design_tokens.dart';
import 'package:wish_list_mobile/features/items/image_compressor.dart';
import 'package:wish_list_mobile/features/items/item_image_picker.dart';
import 'package:wish_list_mobile/features/items/item_models.dart';
import 'package:wish_list_mobile/features/items/item_repository.dart';

// Add/edit item with paste-URL preview confirm (O3A) and optional price (O5A).
// Traceability: [REQ-ITEM-001], [REQ-ITEM-002], [REQ-ITEM-003], [REQ-ITEM-006], [REQ-ARCH-002]
class ItemFormScreen extends StatefulWidget {
  final DesignTokens tokens;
  final AppStrings strings;
  final ItemRepository itemRepository;
  final int wishlistId;
  final WishlistItem? existing;
  final ItemImagePicker? imagePicker;
  final String? initialStoreUrl;
  final String? initialTitle;

  const ItemFormScreen({
    super.key,
    required this.tokens,
    required this.strings,
    required this.itemRepository,
    required this.wishlistId,
    this.existing,
    this.imagePicker,
    this.initialStoreUrl,
    this.initialTitle,
  });

  @override
  State<ItemFormScreen> createState() => _ItemFormScreenState();
}

class _ItemFormScreenState extends State<ItemFormScreen> {
  late final TextEditingController _title;
  late final TextEditingController _specs;
  late final TextEditingController _links;
  late final TextEditingController _price;
  late final TextEditingController _storeUrl;
  late final TextEditingController _storeName;
  late final ItemImagePicker _picker;
  String _priority = 'medium';
  String? _currencyCode;
  LinkPreview? _preview;
  bool _previewConfirmed = false;
  String? _error;
  bool _saving = false;
  List<CompressedImageBlob> _images = const [];

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    final seedTitle = e?.title ?? widget.initialTitle ?? '';
    final seedLinks = e?.links.map((l) => l.url).join('\n') ?? '';
    final shareUrl = widget.initialStoreUrl?.trim() ?? '';
    _title = TextEditingController(text: seedTitle);
    _specs = TextEditingController(text: e?.specifications ?? '');
    _links = TextEditingController(
      text: seedLinks.isNotEmpty
          ? seedLinks
          : (shareUrl.isNotEmpty ? shareUrl : ''),
    );
    _price = TextEditingController(
      text: e?.priceCents != null ? '${e!.priceCents}' : '',
    );
    _currencyCode = e?.currency?.trim().toUpperCase();
    if (_currencyCode != null && _currencyCode!.isEmpty) {
      _currencyCode = null;
    }
    _storeUrl = TextEditingController(text: shareUrl);
    _storeName = TextEditingController(
      text: _extractStoreName(e?.specifications, widget.strings) ?? '',
    );
    _priority = e?.priority ?? 'medium';
    _picker = widget.imagePicker ?? ItemImagePicker();
  }

  static String? _extractStoreName(String? specs, AppStrings s) {
    if (specs == null || specs.trim().isEmpty) return null;
    for (final label in {s.itemStoreLabel, 'Store', 'Tienda'}) {
      final prefix = '$label:';
      for (final line in specs.split('\n')) {
        final trimmed = line.trim();
        if (trimmed.startsWith(prefix)) {
          return trimmed.substring(prefix.length).trim();
        }
      }
    }
    return null;
  }

  @override
  void dispose() {
    _title.dispose();
    _specs.dispose();
    _links.dispose();
    _price.dispose();
    _storeUrl.dispose();
    _storeName.dispose();
    super.dispose();
  }

  Future<void> _previewLink() async {
    setState(() {
      _error = null;
      _preview = null;
      _previewConfirmed = false;
    });
    try {
      final preview = await widget.itemRepository.previewLink(
        url: _storeUrl.text,
      );
      if (!mounted) return;
      if (preview.error != null || preview.isEmptyPreview) {
        setState(() => _error = widget.strings.linkPreviewBlockedError);
        return;
      }
      setState(() => _preview = preview);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.statusCode == 422
            ? widget.strings.linkPreviewInvalidUrlError
            : widget.strings.linkPreviewBlockedError;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _error = widget.strings.linkPreviewBlockedError);
      }
    }
  }

  void _applyPreview() {
    final preview = _preview;
    if (preview == null) return;
    if (_title.text.trim().isEmpty && preview.title.isNotEmpty) {
      _title.text = preview.title;
    }
    if (preview.storeName.trim().isNotEmpty) {
      _storeName.text = preview.storeName.trim();
    }
    if (preview.sourceUrl.isNotEmpty &&
        !_links.text.contains(preview.sourceUrl)) {
      _links.text = [
        if (_links.text.trim().isNotEmpty) _links.text.trim(),
        preview.sourceUrl,
      ].join('\n');
    }
    // [REQ-ITEM-006] O1A/O2A/O3A/O4A: current preview URL wins for suggested money.
    if (preview.suggestedPriceCents != null) {
      _price.text = '${preview.suggestedPriceCents}';
    }
    final currency = preview.suggestedCurrency?.trim().toUpperCase() ?? '';
    setState(() {
      if (currency.isNotEmpty) {
        _currencyCode = currency;
      }
      _previewConfirmed = true;
    });
  }

  Future<void> _pickGallery() async {
    try {
      final remaining = CompressedImageBlob.maxImages - _images.length;
      if (remaining <= 0) return;
      final picked = await _picker.pickFromGallery(maxCount: remaining);
      if (!mounted || picked.isEmpty) return;
      setState(() {
        _images = [..._images, ...picked].take(CompressedImageBlob.maxImages).toList();
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = widget.strings.errorMessage(e));
    }
  }

  Future<void> _pickCamera() async {
    try {
      if (_images.length >= CompressedImageBlob.maxImages) return;
      final shot = await _picker.pickFromCamera();
      if (!mounted || shot == null) return;
      setState(() {
        _images = [..._images, shot];
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = widget.strings.errorMessage(e));
    }
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final linkUrls = _links.text
          .split('\n')
          .map((l) => l.trim())
          .where((l) => l.isNotEmpty)
          .toList(growable: false);
      final priceRaw = _price.text.trim();
      final currencyRaw = (_currencyCode ?? '').trim().toUpperCase();
      final priceCents = priceRaw.isEmpty ? null : int.tryParse(priceRaw);
      final currency = currencyRaw.isEmpty ? null : currencyRaw;
      final specifications = _specificationsWithStore(widget.strings);

      if (widget.existing == null) {
        await widget.itemRepository.createItem(
          wishlistId: widget.wishlistId,
          title: _title.text,
          specifications: specifications,
          priority: _priority,
          priceCents: priceCents,
          currency: currency,
          linkUrls: linkUrls,
          confirmedPreview: _previewConfirmed ? _preview : null,
          images: _images,
        );
      } else {
        await widget.itemRepository.updateItem(
          itemId: widget.existing!.id,
          title: _title.text.trim(),
          specifications: specifications,
          priority: _priority,
          priceCents: priceCents,
          currency: currency,
          linkUrls: linkUrls,
          confirmedPreview: _previewConfirmed ? _preview : null,
          images: _images,
        );
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) setState(() => _error = widget.strings.errorMessage(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  // [REQ-ITEM-006] Fold Tienda into specifications, replacing prior store lines.
  String? _specificationsWithStore(AppStrings s) {
    final store = _storeName.text.trim();
    final cleaned = _stripStoreLines(_specs.text, s);
    if (store.isEmpty) return cleaned.isEmpty ? null : cleaned;

    final storeLine = '${s.itemStoreLabel}: $store';
    return cleaned.isEmpty ? storeLine : '$storeLine\n$cleaned';
  }

  static String _stripStoreLines(String specs, AppStrings s) {
    final labels = {s.itemStoreLabel, 'Store', 'Tienda'};
    return specs
        .split('\n')
        .map((line) => line.trimRight())
        .where((line) {
          final trimmed = line.trim();
          if (trimmed.isEmpty) return false;
          final lower = trimmed.toLowerCase();
          return !labels.any(
            (label) => lower.startsWith('${label.toLowerCase()}:'),
          );
        })
        .join('\n')
        .trim();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.strings;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.existing == null ? s.addItemButton : s.editItemTitle,
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ..._storeUrlPreviewSection(s),
          ..._detailsSection(s),
          ..._photosSection(s),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!, style: TextStyle(color: widget.tokens.primary)),
          ],
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(s.saveItemButton),
          ),
        ],
      ),
    );
  }

  List<Widget> _storeUrlPreviewSection(AppStrings s) {
    return [
      TextField(
        controller: _storeUrl,
        decoration: InputDecoration(labelText: s.pasteStoreUrlLabel),
      ),
      const SizedBox(height: 8),
      OutlinedButton(
        onPressed: _previewLink,
        child: Text(s.previewLinkButton),
      ),
      if (_preview != null) ...[
        const SizedBox(height: 8),
        Text('${_preview!.title}\n${_preview!.imageUrl}'),
        TextButton(
          onPressed: _applyPreview,
          child: Text(s.confirmPreviewButton),
        ),
      ],
      const SizedBox(height: 16),
    ];
  }

  List<Widget> _detailsSection(AppStrings s) {
    return [
      TextField(
        controller: _title,
        decoration: InputDecoration(labelText: s.itemTitleLabel),
      ),
      const SizedBox(height: 8),
      TextField(
        key: const Key('item_store_field'),
        controller: _storeName,
        decoration: InputDecoration(labelText: s.itemStoreLabel),
      ),
      const SizedBox(height: 8),
      DecoratedBox(
        decoration: BoxDecoration(
          color: widget.tokens.specBg,
          border: Border(
            left: BorderSide(color: widget.tokens.accent, width: 4),
          ),
        ),
        child: TextField(
          controller: _specs,
          maxLines: 3,
          decoration: InputDecoration(
            labelText: s.itemSpecsLabel,
            border: InputBorder.none,
            contentPadding: const EdgeInsets.all(12),
          ),
        ),
      ),
      const SizedBox(height: 8),
      Text(s.itemPriorityLabel),
      Wrap(
        spacing: 8,
        children: [
          for (final p in ItemRepository.allowedPriorities)
            ChoiceChip(
              label: Text(s.priorityLabel(p)),
              selected: _priority == p,
              onSelected: (_) => setState(() => _priority = p),
            ),
        ],
      ),
      const SizedBox(height: 8),
      TextField(
        controller: _links,
        maxLines: 3,
        decoration: InputDecoration(labelText: s.itemLinksLabel),
      ),
      const SizedBox(height: 8),
      TextField(
        controller: _price,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(labelText: s.itemPriceLabel),
      ),
      Text(s.itemCurrencyLabel),
      Wrap(
        key: const Key('item_currency_selector'),
        spacing: 8,
        children: [
          for (final code in _currencyOptions())
            ChoiceChip(
              key: Key('currency_option_$code'),
              label: Text(code),
              selected: _currencyCode == code,
              onSelected: (selected) => setState(
                () => _currencyCode = selected ? code : null,
              ),
            ),
        ],
      ),
      const SizedBox(height: 12),
    ];
  }

  List<String> _currencyOptions() {
    final options = [...ItemRepository.selectorCurrencies];
    final current = (_currencyCode ?? '').trim().toUpperCase();
    if (current.length == 3 && !options.contains(current)) {
      options.add(current);
    }
    return options;
  }

  List<Widget> _photosSection(AppStrings s) {
    return [
      Wrap(
        spacing: 8,
        children: [
          OutlinedButton(
            key: const Key('item_gallery_button'),
            onPressed: _saving ? null : _pickGallery,
            child: Text(s.addPhotosGalleryButton),
          ),
          OutlinedButton(
            key: const Key('item_camera_button'),
            onPressed: _saving ? null : _pickCamera,
            child: Text(s.addPhotoCameraButton),
          ),
        ],
      ),
      if (_images.isNotEmpty) ...[
        const SizedBox(height: 8),
        Text('${s.selectedPhotosLabel}: ${_images.length}'),
      ],
    ];
  }
}
