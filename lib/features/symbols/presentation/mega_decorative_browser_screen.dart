import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/text_design/mega_decorative_catalog.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/unicode_fonts.dart';
import '../../../services/library_storage_service.dart';
import '../../../shared/widgets/combining_mark_glyph.dart';
import '../../../shared/widgets/fast_scroll_overlay.dart';
import '../../../shared/widgets/glass_widgets.dart';

/// Fast offline browser & search screen over 3,894+ curated decorative Unicode
/// symbols, combining marks, brackets, rails, arrows, Pro FF (`Lo`) emblems,
/// superscripts (`Lm`/`No`), and emoji — zero PlatformView scroll overhead.
class MegaDecorativeBrowserScreen extends StatefulWidget {
  const MegaDecorativeBrowserScreen({
    super.key,
    this.initialQuery = '',
    this.initialCategory = 'All',
  });

  final String initialQuery;
  final String initialCategory;

  @override
  State<MegaDecorativeBrowserScreen> createState() =>
      _MegaDecorativeBrowserScreenState();
}

class _MegaDecorativeBrowserScreenState
    extends State<MegaDecorativeBrowserScreen> {
  late final TextEditingController _searchController;
  final _scrollController = ScrollController();
  late String _query;
  late String _category;

  @override
  void initState() {
    super.initState();
    _query = widget.initialQuery;
    _category = MegaDecorativeCatalog.categories.contains(widget.initialCategory)
        ? widget.initialCategory
        : 'All';
    _searchController = TextEditingController(text: _query);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _copy(MegaDecorativeEntry entry) async {
    await Clipboard.setData(ClipboardData(text: entry.glyph));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${entry.code} (${entry.name}) copied'),
          duration: const Duration(milliseconds: 1400),
        ),
      );
  }

  Future<void> _favorite(MegaDecorativeEntry entry) async {
    final prefs = await SharedPreferences.getInstance();
    final added = await LibraryStorageService(prefs).toggleFavorite(
      kind: 'character',
      title: entry.code,
      content: entry.glyph,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            added ? 'Saved ${entry.code} to Favorites' : 'Removed from Favorites',
          ),
          duration: const Duration(milliseconds: 1400),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final entries = MegaDecorativeCatalog.search(_query, category: _category);
    final colorScheme = Theme.of(context).colorScheme;
    final secondary = colorScheme.onSurface.withValues(alpha: 0.7);

    return Scaffold(
      appBar: const GlassAppBar(title: Text('Mega Decorative Browser')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: TextField(
              key: const Key('mega-browser-search'),
              controller: _searchController,
              onChanged: (value) => setState(() => _query = value),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search_rounded),
                hintText: 'Search arrow, star, heart, crown, U+2605, ツ…',
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear',
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                        icon: const Icon(Icons.close_rounded),
                      ),
              ),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              primary: false,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                for (final cat in MegaDecorativeCatalog.categories)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(cat),
                      selected: _category == cat,
                      onSelected: (_) => setState(() => _category = cat),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '$_category · tap to copy, long-press to save',
                    style: TextStyle(fontSize: 12, color: secondary),
                  ),
                ),
                Text(
                  '${entries.length}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.secondary,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: entries.isEmpty
                ? const Center(child: Text('No matching symbols found.'))
                : FastScrollOverlay(
                    controller: _scrollController,
                    bottomInset: 16,
                    child: GridView.builder(
                      key: PageStorageKey('mega-browser-grid-$_category'),
                      controller: _scrollController,
                      primary: false,
                      physics: const ClampingScrollPhysics(
                        parent: AlwaysScrollableScrollPhysics(),
                      ),
                      padding: const EdgeInsets.fromLTRB(12, 4, 34, 24),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 4,
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                      childAspectRatio: 0.92,
                    ),
                    itemCount: entries.length,
                    itemBuilder: (context, index) {
                      final entry = entries[index];
                      return Material(
                        color: colorScheme.surface.withValues(alpha: 0.9),
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => _copy(entry),
                          onLongPress: () => _favorite(entry),
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: colorScheme.outline.withValues(alpha: 0.4),
                              ),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Expanded(
                                  child: Center(
                                    child: entry.isCombiningMark
                                        ? CombiningMarkGlyph(
                                            value: entry.glyph,
                                            size: 26,
                                            color: colorScheme.onSurface,
                                          )
                                        : entry.codePoint == 0x3164 ||
                                                entry.codePoint == 0x2800 ||
                                                entry.codePoint == 0xFFA0
                                            ? Text(
                                                'SPACE',
                                                style: TextStyle(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w700,
                                                  color: colorScheme.primary,
                                                ),
                                              )
                                            : Text(
                                                entry.glyph,
                                                style: unicodeTextStyle(
                                                  fontSize: 26,
                                                  color: colorScheme.onSurface,
                                                  fallback: fallbackForCluster(
                                                    entry.glyph,
                                                  ),
                                                ),
                                              ),
                                  ),
                                ),
                                Text(
                                  entry.code,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 9,
                                    color: secondary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  entry.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 8.5,
                                    color: secondary,
                                  ),
                                ),
                              ],
                            ),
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
