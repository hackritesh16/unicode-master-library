import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/theme/unicode_fonts.dart';
import '../../../services/symbol_collections_service.dart';
import '../../../shared/widgets/glass_widgets.dart';
import '../../classic_pad/presentation/native_unicode_editor.dart';

/// Playlist-style bottom sheet allowing the user to add (or remove) any styled
/// name, bio, or Unicode symbol into one or more custom collections.
Future<void> showAddToCollectionSheet(
  BuildContext context, {
  required String value,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _AddToCollectionSheet(value: value),
  );
}

class _AddToCollectionSheet extends StatefulWidget {
  const _AddToCollectionSheet({required this.value});

  final String value;

  @override
  State<_AddToCollectionSheet> createState() => _AddToCollectionSheetState();
}

class _AddToCollectionSheetState extends State<_AddToCollectionSheet> {
  SymbolCollectionsService? _service;
  List<SymbolCollection> _collections = const [];
  bool _loading = true;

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

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          duration: const Duration(milliseconds: 1400),
        ),
      );
  }

  Future<void> _createAndAdd() async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => const _NewCollectionDialog(),
    );
    if (name == null || name.trim().isEmpty || _service == null || !mounted) {
      return;
    }
    final created = await _service!.createCollection(
      name.trim(),
      initialItems: [widget.value],
    );
    if (!mounted) return;
    _refresh();
    _toast('Added to "${created.name}"');
  }

  Future<void> _toggle(SymbolCollection collection) async {
    final service = _service;
    if (service == null) return;
    final alreadyIn = collection.items.contains(widget.value);
    if (alreadyIn) {
      await service.removeItem(collection.id, widget.value);
      if (!mounted) return;
      _refresh();
      _toast('Removed from "${collection.name}"');
    } else {
      await service.addItem(collection.id, widget.value);
      if (!mounted) return;
      _refresh();
      _toast('Added to "${collection.name}"');
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final secondary = colorScheme.onSurfaceVariant;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.72,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Add to collection',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: colorScheme.primary.withValues(alpha: 0.28),
                    width: 0.9,
                  ),
                ),
                child: NativeUnicodeText(
                  text: widget.value,
                  fontSize: 18,
                  maxLines: 2,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 10),
              ListTile(
                key: const Key('create-collection-from-picker'),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                leading: IconBadge(
                  icon: Icons.add_rounded,
                  color: colorScheme.primary,
                  size: 40,
                  iconSize: 22,
                  radius: 12,
                ),
                title: const Text('New collection'),
                subtitle: Text(
                  'Create a playlist & save this item',
                  style: TextStyle(fontSize: 12, color: secondary),
                ),
                onTap: _createAndAdd,
              ),
              const Divider(height: 12),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_collections.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    'No collections yet. Tap "New collection" above to create one.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: secondary),
                  ),
                )
              else
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    primary: false,
                    physics: const ClampingScrollPhysics(),
                    itemCount: _collections.length,
                    itemBuilder: (context, index) {
                      final col = _collections[index];
                      final saved = col.items.contains(widget.value);
                      return ListTile(
                        key: Key('collection-option-${col.id}'),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        leading: Icon(
                          Icons.playlist_play_rounded,
                          color: saved ? colorScheme.primary : secondary,
                          size: 28,
                        ),
                        title: Text(
                          col.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: unicodeTextStyle(
                            fontSize: 15,
                            color: colorScheme.onSurface,
                          ),
                        ),
                        subtitle: Text(
                          col.items.length == 1
                              ? '1 item'
                              : '${col.items.length} items',
                          style: TextStyle(fontSize: 12, color: secondary),
                        ),
                        trailing: Icon(
                          saved
                              ? Icons.check_circle_rounded
                              : Icons.add_circle_outline_rounded,
                          color: saved ? colorScheme.primary : secondary,
                        ),
                        onTap: () => _toggle(col),
                      );
                    },
                  ),
                ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Done'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NewCollectionDialog extends StatefulWidget {
  const _NewCollectionDialog();

  @override
  State<_NewCollectionDialog> createState() => _NewCollectionDialogState();
}

class _NewCollectionDialogState extends State<_NewCollectionDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('New collection'),
      content: TextField(
        key: const Key('new-collection-name-input'),
        controller: _controller,
        autofocus: true,
        maxLength: 40,
        decoration: const InputDecoration(
          labelText: 'Collection name',
          hintText: 'e.g. Free Fire Names, Pro Bio',
          counterText: '',
        ),
        onSubmitted: (v) => Navigator.of(context).pop(v),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('new-collection-confirm'),
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: const Text('Create & Add'),
        ),
      ],
    );
  }
}
