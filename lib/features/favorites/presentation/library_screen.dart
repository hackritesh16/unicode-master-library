import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/unicode_fonts.dart';
import '../../../providers/app_settings_provider.dart';
import '../../../services/library_storage_service.dart';
import '../../../services/share_service.dart';
import '../../../shared/widgets/fast_scroll_overlay.dart';
import '../../../shared/widgets/glass_widgets.dart';
import '../../symbols/presentation/add_to_collection_sheet.dart';

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  final _searchController = TextEditingController();
  final _favScroll = ScrollController();
  final _historyScroll = ScrollController();
  LibraryStorageService? _storage;
  List<LibraryEntry> _favorites = const [];
  List<LibraryEntry> _history = const [];
  bool _loading = true;
  int _tab = 0;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _favScroll.dispose();
    _historyScroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final preferences = await SharedPreferences.getInstance();
    final storage = LibraryStorageService(preferences);
    if (!mounted) return;
    setState(() {
      _storage = storage;
      _favorites = storage.getFavorites();
      _history = storage.getHistory();
      _loading = false;
    });
  }

  Future<void> _refresh() async {
    final storage = _storage;
    if (storage == null) return;
    setState(() {
      _favorites = storage.getFavorites();
      _history = storage.getHistory();
    });
  }

  List<LibraryEntry> _filter(List<LibraryEntry> items) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return items;
    return items
        .where((e) =>
            e.title.toLowerCase().contains(q) ||
            e.content.toLowerCase().contains(q))
        .toList();
  }

  Future<void> _remove(LibraryEntry entry) async {
    final storage = _storage;
    if (storage == null) return;
    if (_tab == 0) {
      await storage.removeFavorite(entry.id);
    } else {
      await storage.removeHistory(entry.id);
    }
    await _refresh();
  }

  Future<void> _clearHistory() async {
    await _storage?.clearHistory();
    await _refresh();
  }

  Future<void> _copy(LibraryEntry entry, AppStrings strings) async {
    await Clipboard.setData(ClipboardData(text: entry.content));
    await _storage?.addHistory(
      kind: entry.kind,
      title: entry.title,
      content: entry.content,
    );
    await _refresh();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(strings.copiedFromLibrary)),
    );
  }

  Future<void> _share(LibraryEntry entry) async {
    await ShareService.shareText(entry.content, subject: entry.title);
  }

  Future<void> _editFavorite(LibraryEntry entry, AppStrings strings) async {
    final result = await showDialog<({String title, String content})>(
      context: context,
      builder: (_) => _EditFavoriteDialog(
        initialTitle: entry.title,
        initialContent: entry.content,
        strings: strings,
      ),
    );
    if (result == null || _storage == null || result.title.isEmpty) return;
    await _storage!.updateFavorite(
      entry.id,
      title: result.title,
      content: result.content,
    );
    await _refresh();
  }

  Future<void> _duplicateFavorite(LibraryEntry entry) async {
    await _storage?.duplicateFavorite(entry.id);
    await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final colorScheme = Theme.of(context).colorScheme;
    final secondaryText = colorScheme.onSurface.withValues(alpha: 0.7);
    final source = _tab == 0 ? _favorites : _history;
    final entries = _filter(source);

    return Scaffold(
      appBar: GlassAppBar(
        title: Text(strings.libraryTitle),
        actions: [
          IconButton(
            tooltip: strings.openCollections,
            onPressed: () => context.push('/collections'),
            icon: const Icon(Icons.collections_bookmark_outlined),
          ),
          if (_tab == 1 && _history.isNotEmpty)
            IconButton(
              tooltip: strings.clearHistory,
              onPressed: _clearHistory,
              icon: const Icon(Icons.delete_sweep_outlined),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: SegmentedButton<int>(
                    segments: [
                      ButtonSegment(
                        value: 0,
                        label: Text(strings.tabFavorites),
                        icon: const Icon(Icons.bookmark_rounded),
                      ),
                      ButtonSegment(
                        value: 1,
                        label: Text(strings.tabHistory),
                        icon: const Icon(Icons.history_rounded),
                      ),
                    ],
                    selected: {_tab},
                    onSelectionChanged: (selection) =>
                        setState(() => _tab = selection.first),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: TextField(
                    key: const Key('library-search-field'),
                    controller: _searchController,
                    onChanged: (value) => setState(() => _query = value),
                    decoration: InputDecoration(
                      hintText: strings.searchLibraryHint,
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              tooltip: strings.clearSearch,
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _query = '');
                              },
                              icon: const Icon(Icons.close_rounded),
                            ),
                    ),
                  ),
                ),
                Expanded(
                  child: entries.isEmpty
                      ? _EmptyLibrary(
                          isHistory: _tab == 1,
                          isFiltered: _query.trim().isNotEmpty,
                          strings: strings,
                        )
                      : FastScrollOverlay(
                          controller: _tab == 0 ? _favScroll : _historyScroll,
                          bottomInset: 76,
                          child: ListView.separated(
                            key: PageStorageKey('library-list-$_tab'),
                            controller:
                                _tab == 0 ? _favScroll : _historyScroll,
                            primary: false,
                            physics: const ClampingScrollPhysics(
                              parent: AlwaysScrollableScrollPhysics(),
                            ),
                            padding: const EdgeInsets.fromLTRB(16, 0, 34, 110),
                            itemCount: entries.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 8),
                            itemBuilder: (context, index) {
                            final entry = entries[index];
                            return GlassSurface(
                              blurEnabled: false,
                              padding: EdgeInsets.zero,
                              child: ListTile(
                                onTap: () => _copy(entry, strings),
                                title: Text(entry.title),
                                subtitle: UnicodeRichText(
                                  text: entry.content,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  fontSize: 15,
                                  height: 1.4,
                                  color: secondaryText,
                                ),
                                leading: IconBadge(
                                  icon: entry.kind == 'symbol'
                                      ? Icons.interests_rounded
                                      : Icons.text_fields_rounded,
                                  color: entry.kind == 'symbol'
                                      ? AppAccents.rose
                                      : colorScheme.primary,
                                  size: 38,
                                  iconSize: 19,
                                  radius: 10,
                                ),
                                trailing: PopupMenuButton<String>(
                                  onSelected: (action) {
                                    if (action == 'copy') _copy(entry, strings);
                                    if (action == 'share') _share(entry);
                                    if (action == 'collection') {
                                      showAddToCollectionSheet(
                                        context,
                                        value: entry.content,
                                      );
                                    }
                                    if (action == 'edit') {
                                      _editFavorite(entry, strings);
                                    }
                                    if (action == 'duplicate') {
                                      _duplicateFavorite(entry);
                                    }
                                    if (action == 'remove') _remove(entry);
                                  },
                                  itemBuilder: (_) => [
                                    PopupMenuItem(
                                      value: 'copy',
                                      child: Text(strings.copy),
                                    ),
                                    PopupMenuItem(
                                      value: 'share',
                                      child: Text(strings.share),
                                    ),
                                    PopupMenuItem(
                                      value: 'collection',
                                      child: Text(strings.addToCollection),
                                    ),
                                    if (_tab == 0) ...[
                                      PopupMenuItem(
                                        value: 'edit',
                                        child: Text(strings.edit),
                                      ),
                                      PopupMenuItem(
                                        value: 'duplicate',
                                        child: Text(strings.duplicate),
                                      ),
                                    ],
                                    PopupMenuItem(
                                      value: 'remove',
                                      child: Text(strings.remove),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                ),
              ],
            ),
    );
  }
}

class _EditFavoriteDialog extends StatefulWidget {
  const _EditFavoriteDialog({
    required this.initialTitle,
    required this.initialContent,
    required this.strings,
  });

  final String initialTitle;
  final String initialContent;
  final AppStrings strings;

  @override
  State<_EditFavoriteDialog> createState() => _EditFavoriteDialogState();
}

class _EditFavoriteDialogState extends State<_EditFavoriteDialog> {
  late final TextEditingController _titleController =
      TextEditingController(text: widget.initialTitle);
  late final TextEditingController _contentController =
      TextEditingController(text: widget.initialContent);

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = widget.strings;
    return AlertDialog(
      title: Text(strings.editFavoriteTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const Key('favorite-edit-title'),
            controller: _titleController,
            decoration: InputDecoration(labelText: strings.titleLabel),
          ),
          const SizedBox(height: 10),
          TextField(
            key: const Key('favorite-edit-content'),
            controller: _contentController,
            decoration: InputDecoration(labelText: strings.contentLabel),
            maxLines: 3,
            minLines: 1,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(strings.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, (
            title: _titleController.text.trim(),
            content: _contentController.text,
          )),
          child: Text(strings.save),
        ),
      ],
    );
  }
}

class _EmptyLibrary extends StatelessWidget {
  const _EmptyLibrary({
    required this.isHistory,
    required this.isFiltered,
    required this.strings,
  });

  final bool isHistory;
  final bool isFiltered;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final secondary = scheme.onSurfaceVariant;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: GlassSurface(
          blurEnabled: false,
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 30),
          radius: AppSpacing.radiusCard,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconBadge(
                icon: isFiltered
                    ? Icons.search_off_rounded
                    : isHistory
                        ? Icons.history_rounded
                        : Icons.bookmark_border_rounded,
                color: isHistory ? AppAccents.cyan : scheme.primary,
                size: 56,
                iconSize: 28,
                radius: 16,
              ),
              const SizedBox(height: 16),
              Text(
                isFiltered
                    ? strings.noMatchingItems
                    : isHistory
                        ? strings.emptyHistoryTitle
                        : strings.emptyFavoritesTitle,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              if (!isFiltered) ...[
                const SizedBox(height: 6),
                Text(
                  isHistory
                      ? strings.emptyHistorySubtitle
                      : strings.emptyFavoritesSubtitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: secondary),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
