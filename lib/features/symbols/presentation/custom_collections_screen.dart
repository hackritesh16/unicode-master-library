import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/unicode_fonts.dart';
import '../../../core/unicode/code_point.dart';
import '../../../providers/app_settings_provider.dart';
import '../../../services/share_service.dart';
import '../../../services/symbol_collections_service.dart';
import '../../../shared/widgets/fast_scroll_overlay.dart';
import '../../../shared/widgets/glass_widgets.dart';

/// Offline manager for user-created groups of Unicode symbols, emojis, and
/// code points (`U+XXXX`).
class CustomCollectionsScreen extends ConsumerStatefulWidget {
  const CustomCollectionsScreen({super.key});

  @override
  ConsumerState<CustomCollectionsScreen> createState() =>
      _CustomCollectionsScreenState();
}

class _CustomCollectionsScreenState
    extends ConsumerState<CustomCollectionsScreen> {
  final _scrollController = ScrollController();
  SymbolCollectionsService? _service;
  List<SymbolCollection> _collections = const [];
  bool _loading = true;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final service = SymbolCollectionsService(prefs);
    if (!mounted) return;
    setState(() {
      _service = service;
      _collections = service.getCollections();
      _loading = false;
    });
  }

  void _refresh() {
    final service = _service;
    if (service == null) return;
    setState(() => _collections = service.getCollections());
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  /// Resolves either a literal symbol/text string or a hex code point query
  /// such as `U+2605` / `0x2605` (only when explicitly prefixed so plain text
  /// like `AB` stays literal).
  static String? _resolveSymbolInput(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    final lower = trimmed.toLowerCase();
    if (lower.startsWith('u+') || lower.startsWith('0x')) {
      final cp = tryParseCodePointQuery(trimmed);
      if (cp == null || !isUnicodeScalar(cp)) return null;
      return String.fromCharCode(cp);
    }
    return trimmed;
  }

  Future<void> _createCollectionDialog(AppStrings strings) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _CollectionNameDialog(
        fieldKey: const Key('collection-name-field'),
        title: strings.newCollection,
        labelText: strings.collectionNameLabel,
        hintText: strings.collectionNameHint,
        cancelLabel: strings.cancel,
        confirmLabel: strings.create,
      ),
    );
    if (name == null || name.isEmpty || _service == null) return;
    await _service!.createCollection(name);
    _refresh();
  }

  Future<void> _renameCollectionDialog(
    SymbolCollection collection,
    AppStrings strings,
  ) async {
    final newName = await showDialog<String>(
      context: context,
      builder: (_) => _CollectionNameDialog(
        title: strings.rename,
        initialValue: collection.name,
        labelText: strings.collectionNameLabel,
        cancelLabel: strings.cancel,
        confirmLabel: strings.save,
      ),
    );
    if (newName == null || newName.isEmpty || _service == null) return;
    await _service!.renameCollection(collection.id, newName);
    _refresh();
  }

  Future<void> _addSymbolDialog(
    SymbolCollection collection,
    AppStrings strings,
  ) async {
    final symbol = await showDialog<String>(
      context: context,
      builder: (_) => _AddSymbolDialog(
        title: strings.addSymbol,
        hintText: strings.addSymbolHint,
        invalidMessage: strings.invalidCodePoint,
        cancelLabel: strings.cancel,
        confirmLabel: strings.add,
        resolver: _resolveSymbolInput,
      ),
    );
    if (symbol == null || _service == null) return;
    await _service!.addItem(collection.id, symbol);
    _refresh();
  }

  Future<void> _exportJson(AppStrings strings) async {
    final service = _service;
    if (service == null) return;
    await Clipboard.setData(ClipboardData(text: service.exportJson()));
    _showMessage(strings.exportedToClipboard);
  }

  Future<void> _importJson(AppStrings strings) async {
    final service = _service;
    if (service == null) return;
    final clip = await Clipboard.getData(Clipboard.kTextPlain);
    final raw = clip?.text?.trim() ?? '';
    if (raw.isEmpty) {
      _showMessage(strings.importFailed);
      return;
    }
    try {
      await service.importJson(raw, merge: true);
      _refresh();
      _showMessage(strings.importSuccess);
    } on FormatException {
      _showMessage(strings.importFailed);
    } on TypeError {
      _showMessage(strings.importFailed);
    }
  }

  Future<void> _copy(String text, AppStrings strings) async {
    await Clipboard.setData(ClipboardData(text: text));
    _showMessage('${strings.copied}: $text');
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: GlassAppBar(
        title: Text(strings.collectionsTitle),
        actions: [
          PopupMenuButton<String>(
            onSelected: (action) {
              if (action == 'export') _exportJson(strings);
              if (action == 'import') _importJson(strings);
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'export',
                child: Text(strings.exportJson),
              ),
              PopupMenuItem(
                value: 'import',
                child: Text(strings.importJson),
              ),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _service == null
            ? null
            : () => _createCollectionDialog(strings),
        icon: const Icon(Icons.add_rounded),
        label: Text(strings.newCollection),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _collections.isEmpty
              ? _EmptyCollections(strings: strings)
              : FastScrollOverlay(
                  controller: _scrollController,
                  bottomInset: 88,
                  child: ListView.separated(
                    key: const PageStorageKey('custom-collections-list'),
                    controller: _scrollController,
                    primary: false,
                    physics: const ClampingScrollPhysics(
                      parent: AlwaysScrollableScrollPhysics(),
                    ),
                    padding: const EdgeInsets.fromLTRB(16, 16, 34, 100),
                  itemCount: _collections.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final collection = _collections[index];
                    return GlassSurface(
                      blurEnabled: false,
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.folder_special_rounded,
                                color: colorScheme.primary,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      collection.name,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                    Text(
                                      strings.collectionItemsCount(
                                        collection.items.length,
                                      ),
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            color: colorScheme.onSurface
                                                .withValues(alpha: 0.7),
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: strings.addSymbol,
                                onPressed: () =>
                                    _addSymbolDialog(collection, strings),
                                icon: const Icon(Icons.add_circle_outline),
                              ),
                              PopupMenuButton<String>(
                                onSelected: (action) async {
                                  if (action == 'share') {
                                    await ShareService.shareText(
                                      collection.items.join(' '),
                                      subject: collection.name,
                                    );
                                  }
                                  if (action == 'copy') {
                                    await _copy(
                                      collection.items.join(' '),
                                      strings,
                                    );
                                  }
                                  if (action == 'rename') {
                                    await _renameCollectionDialog(
                                      collection,
                                      strings,
                                    );
                                  }
                                  if (action == 'delete') {
                                    await _service
                                        ?.deleteCollection(collection.id);
                                    _refresh();
                                  }
                                },
                                itemBuilder: (_) => [
                                  if (collection.items.isNotEmpty) ...[
                                    PopupMenuItem(
                                      value: 'copy',
                                      child: Text(strings.copy),
                                    ),
                                    PopupMenuItem(
                                      value: 'share',
                                      child: Text(strings.share),
                                    ),
                                  ],
                                  PopupMenuItem(
                                    value: 'rename',
                                    child: Text(strings.rename),
                                  ),
                                  PopupMenuItem(
                                    value: 'delete',
                                    child: Text(strings.delete),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          if (collection.items.isEmpty)
                            Text(
                              strings.emptyCollectionItems,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color: colorScheme.onSurface
                                        .withValues(alpha: 0.65),
                                  ),
                            )
                          else
                            Wrap(
                              spacing: AppSpacing.sm,
                              runSpacing: AppSpacing.sm,
                              children: collection.items.map((item) {
                                return InputChip(
                                  label: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 260,
                                    ),
                                    child: UnicodeRichText(
                                      text: item,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      fontSize: 18,
                                      color: colorScheme.onSurface,
                                    ),
                                  ),
                                  onPressed: () => _copy(item, strings),
                                  onDeleted: () async {
                                    await _service?.removeItem(
                                      collection.id,
                                      item,
                                    );
                                    _refresh();
                                  },
                                );
                              }).toList(),
                            ),
                        ],
                      ),
                    );
                  },
                ),
              ),
    );
  }
}

class _CollectionNameDialog extends StatefulWidget {
  const _CollectionNameDialog({
    required this.title,
    required this.labelText,
    required this.cancelLabel,
    required this.confirmLabel,
    this.fieldKey,
    this.initialValue = '',
    this.hintText,
  });

  final Key? fieldKey;
  final String title;
  final String initialValue;
  final String labelText;
  final String? hintText;
  final String cancelLabel;
  final String confirmLabel;

  @override
  State<_CollectionNameDialog> createState() => _CollectionNameDialogState();
}

class _CollectionNameDialogState extends State<_CollectionNameDialog> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.initialValue);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        key: widget.fieldKey,
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(
          labelText: widget.labelText,
          hintText: widget.hintText,
        ),
        onSubmitted: (value) => Navigator.pop(context, value.trim()),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(widget.cancelLabel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _controller.text.trim()),
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}

class _AddSymbolDialog extends StatefulWidget {
  const _AddSymbolDialog({
    required this.title,
    required this.hintText,
    required this.invalidMessage,
    required this.cancelLabel,
    required this.confirmLabel,
    required this.resolver,
  });

  final String title;
  final String hintText;
  final String invalidMessage;
  final String cancelLabel;
  final String confirmLabel;
  final String? Function(String) resolver;

  @override
  State<_AddSymbolDialog> createState() => _AddSymbolDialogState();
}

class _AddSymbolDialogState extends State<_AddSymbolDialog> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit(String raw) {
    final resolved = widget.resolver(raw);
    if (resolved == null) {
      setState(() => _error = widget.invalidMessage);
      return;
    }
    Navigator.pop(context, resolved);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        key: const Key('collection-symbol-field'),
        controller: _controller,
        autofocus: true,
        decoration: InputDecoration(
          hintText: widget.hintText,
          errorText: _error,
        ),
        onSubmitted: _submit,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(widget.cancelLabel),
        ),
        FilledButton(
          onPressed: () => _submit(_controller.text),
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}

class _EmptyCollections extends StatelessWidget {
  const _EmptyCollections({required this.strings});

  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final secondary =
        Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.68);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.collections_bookmark_outlined,
                size: 48, color: secondary),
            const SizedBox(height: 14),
            Text(
              strings.emptyCollectionsTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Text(
              strings.emptyCollectionsSubtitle,
              textAlign: TextAlign.center,
              style: TextStyle(color: secondary),
            ),
          ],
        ),
      ),
    );
  }
}
