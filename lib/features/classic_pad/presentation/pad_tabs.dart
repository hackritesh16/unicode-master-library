import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/unicode_fonts.dart';
import '../../../core/unicode/code_point.dart';
import '../../../database/pad_repository.dart';
import '../../../database/unicode_explorer_repository.dart';
import '../../../database/unicode_library_repository.dart';
import '../../../providers/unicode_db_provider.dart';
import '../../../providers/unicode_library_provider.dart';
import '../../../shared/widgets/combining_mark_glyph.dart';
import '../data/pad_store.dart';
import '../domain/pad_logic.dart';
import 'pad_grid.dart';

const _noData = 'Unicode data is needed here. Download it in Settings.';

final padRepositoryProvider = FutureProvider<PadRepository>((ref) async {
  return PadRepository(await ref.watch(unicodeDatabaseProvider.future));
});

final _runsProvider = FutureProvider.autoDispose
    .family<CodePointRuns, (int, int, String?)>((ref, key) async {
  final repository = await ref.watch(padRepositoryProvider.future);
  return repository.assigned(key.$1, key.$2, maxAge: key.$3);
});

final _emojiGroupsProvider =
    FutureProvider.autoDispose<List<String>>((ref) async {
  return (await ref.watch(padRepositoryProvider.future)).emojiGroups();
});

final _emojiProvider = FutureProvider.autoDispose
    .family<List<String>, String>((ref, group) async {
  return (await ref.watch(padRepositoryProvider.future)).emojiInGroup(group);
});

/// Settings and actions every tab shares.
class PadTabContext {
  const PadTabContext({
    required this.settings,
    required this.onInsert,
    required this.onDetail,
    required this.onSettings,
    required this.describe,
  });

  final PadSettings settings;
  final ValueChanged<String> onInsert;
  final ValueChanged<String> onDetail;
  final ValueChanged<PadSettings> onSettings;
  final Future<String> Function(String value) describe;

  PadGrid grid(
    int count,
    String Function(int) itemAt, {
    String emptyText = 'Nothing here yet.',
    String? highlightedValue,
    ScrollController? scrollController,
  }) =>
      PadGrid(
        itemCount: count,
        itemAt: itemAt,
        columns: settings.columns,
        listMode: settings.listMode,
        onInsert: onInsert,
        onDetail: onDetail,
        describe: describe,
        emptyText: emptyText,
        highlightedValue: highlightedValue,
        scrollController: scrollController,
        useDeviceFont: settings.useDeviceFont,
      );
}

/// Every Unicode block, one at a time, with jump-to.
class BlockTab extends ConsumerStatefulWidget {
  const BlockTab({
    required this.pad,
    this.targetCodePoint,
    this.jumpToken = 0,
    super.key,
  });

  final PadTabContext pad;
  final int? targetCodePoint;
  final int jumpToken;

  @override
  ConsumerState<BlockTab> createState() => _BlockTabState();
}

class _BlockTabState extends ConsumerState<BlockTab>
    with AutomaticKeepAliveClientMixin {
  final _scrollController = ScrollController();
  int _index = 0;
  int _lastJumpToken = 0;
  int? _highlightedCodePoint;
  bool _pendingScroll = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _applyJumpIfNeeded(List<BlockSummary> blocks) {
    final target = widget.targetCodePoint;
    if (widget.jumpToken == _lastJumpToken || target == null) return;
    _lastJumpToken = widget.jumpToken;
    final found = blocks.indexWhere((b) => b.start <= target && target <= b.end);
    if (found >= 0) {
      _index = found;
      _highlightedCodePoint = target;
      _pendingScroll = true;
    }
  }

  void _scrollToHighlight(CodePointRuns runs, double gridWidth) {
    final target = _highlightedCodePoint;
    if (!_pendingScroll || target == null) return;
    final pos = runs.indexOf(target);
    _pendingScroll = false;
    if (pos < 0) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      final maxExtent = _scrollController.position.maxScrollExtent;
      final double desiredOffset;
      if (widget.pad.settings.listMode) {
        desiredOffset = pos * 56.0;
      } else {
        final cols = widget.pad.settings.columns.clamp(1, 64);
        final cellWidth = ((gridWidth - 12 - (cols - 1) * 2) / cols)
            .clamp(12.0, 200.0);
        final row = pos ~/ cols;
        desiredOffset = (row - 1) * (cellWidth + 2);
      }
      _scrollController.jumpTo(desiredOffset.clamp(0.0, maxExtent));
    });
  }

  Future<void> _jump(List<BlockSummary> blocks) async {
    var query = '';
    final chosen = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) {
          final matches = [
            for (var i = 0; i < blocks.length; i++)
              if ('${blocks[i].range} ${blocks[i].name}'
                  .toLowerCase()
                  .contains(query))
                i,
          ];
          return SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.75,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TextField(
                    decoration: const InputDecoration(labelText: 'Jump to'),
                    onChanged: (value) =>
                        setSheetState(() => query = value.toLowerCase()),
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: matches.length,
                    itemBuilder: (context, i) => ListTile(
                      title: Text(blocks[matches[i]].name),
                      subtitle: Text(blocks[matches[i]].range),
                      onTap: () => Navigator.pop(context, matches[i]),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
    if (chosen != null && mounted) setState(() => _index = chosen);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final blocks = ref.watch(blockSummariesProvider).valueOrNull;
    if (blocks == null || blocks.isEmpty) {
      return const Center(child: Text(_noData, textAlign: TextAlign.center));
    }
    _applyJumpIfNeeded(blocks);
    final index = _index.clamp(0, blocks.length - 1);
    final block = blocks[index];
    final runs = ref
        .watch(
          _runsProvider((block.start, block.end, widget.pad.settings.maxAge)),
        )
        .valueOrNull;
    final highlightedValue = _highlightedCodePoint != null &&
            block.start <= _highlightedCodePoint! &&
            _highlightedCodePoint! <= block.end
        ? String.fromCharCode(_highlightedCodePoint!)
        : null;
    return Column(
      children: [
        Row(
          children: [
            IconButton(
              tooltip: 'Previous block',
              onPressed: index == 0
                  ? null
                  : () => setState(() {
                        _index = index - 1;
                        _highlightedCodePoint = null;
                      }),
              icon: const Icon(Icons.chevron_left_rounded),
            ),
            Expanded(
              child: TextButton(
                onPressed: () => _jump(blocks),
                child: Text(
                  '${block.start.toRadixString(16).toUpperCase()} ${block.name}',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Next block',
              onPressed: index == blocks.length - 1
                  ? null
                  : () => setState(() {
                        _index = index + 1;
                        _highlightedCodePoint = null;
                      }),
              icon: const Icon(Icons.chevron_right_rounded),
            ),
          ],
        ),
        Expanded(
          child: runs == null
              ? const Center(child: CircularProgressIndicator())
              : LayoutBuilder(
                  builder: (context, constraints) {
                    _scrollToHighlight(runs, constraints.maxWidth);
                    return widget.pad.grid(
                      runs.length,
                      (i) => String.fromCharCode(runs[i]),
                      emptyText: 'No characters to show in this block.',
                      highlightedValue: highlightedValue,
                      scrollController: _scrollController,
                    );
                  },
                ),
        ),
      ],
    );
  }
}

/// Search by name, alias, block, script, character or code point.
class FindTab extends ConsumerStatefulWidget {
  const FindTab({required this.pad, super.key});

  final PadTabContext pad;

  @override
  ConsumerState<FindTab> createState() => _FindTabState();
}

class _FindTabState extends ConsumerState<FindTab>
    with AutomaticKeepAliveClientMixin {
  List<ExplorerEntry> _results = const [];
  String _message = 'Type a character name, for example "arrow" or "dot".';
  int _generation = 0;

  @override
  bool get wantKeepAlive => true;

  Future<void> _search(String query) async {
    final generation = ++_generation;
    if (query.trim().isEmpty) {
      setState(() => _results = const []);
      return;
    }
    try {
      final db = await ref.read(unicodeDatabaseProvider.future);
      final found =
          await UnicodeExplorerRepository(db).search(query, limit: 300);
      if (!mounted || generation != _generation) return;
      setState(() {
        _results = found.where((e) => isUnicodeScalar(e.codePoint)).toList();
        _message = 'No matches. Is the Unicode data downloaded?';
      });
    } catch (e) {
      if (!mounted || generation != _generation) return;
      setState(() => _message = 'Search failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          child: TextField(
            decoration: const InputDecoration(
              hintText: 'Find a character',
              prefixIcon: Icon(Icons.search_rounded),
            ),
            onChanged: _search,
          ),
        ),
        Expanded(
          child: widget.pad.grid(
            _results.length,
            (i) => String.fromCharCode(_results[i].codePoint),
            emptyText: _message,
          ),
        ),
      ],
    );
  }
}

/// Types a character by its hexadecimal code point.
class CodeInputTab extends StatefulWidget {
  const CodeInputTab({required this.pad, super.key});

  final PadTabContext pad;

  @override
  State<CodeInputTab> createState() => _CodeInputTabState();
}

class _CodeInputTabState extends State<CodeInputTab>
    with AutomaticKeepAliveClientMixin {
  String _query = '';

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final cp = tryParseCodePointQuery(_query);
    final value =
        cp != null && isUnicodeScalar(cp) ? String.fromCharCode(cp) : null;
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        TextField(
          key: const Key('pad-code-input'),
          decoration: InputDecoration(
            labelText: 'Code point (U+1F600, 0x41 or 41)',
            errorText: _query.isNotEmpty && value == null
                ? 'Invalid code point'
                : null,
          ),
          onChanged: (text) => setState(() => _query = text),
        ),
        const SizedBox(height: 12),
        if (value != null)
          ListTile(
            leading: isCombiningMarkValue(value)
                ? CombiningMarkGlyph(
                    value: value,
                    size: 32,
                    color: Theme.of(context).colorScheme.onSurface,
                    useDeviceFont: widget.pad.settings.useDeviceFont,
                  )
                : Text(
                    padGlyph(value),
                    style: unicodeTextStyle(
                      fontSize: 32,
                      color: Theme.of(context).colorScheme.onSurface,
                      useDeviceFont: widget.pad.settings.useDeviceFont,
                      fallback: fallbackForCluster(value),
                    ),
                  ),
            title: Text(formatCodePoint(cp!)),
            trailing: FilledButton(
              onPressed: () => widget.pad.onInsert(value),
              child: const Text('Insert'),
            ),
            onTap: () => widget.pad.onDetail(value),
          ),
      ],
    );
  }
}

/// Emoji by group, with a skin tone selector.
class EmojiTab extends ConsumerStatefulWidget {
  const EmojiTab({required this.pad, super.key});

  final PadTabContext pad;

  @override
  ConsumerState<EmojiTab> createState() => _EmojiTabState();
}

class _EmojiTabState extends ConsumerState<EmojiTab>
    with AutomaticKeepAliveClientMixin {
  String? _group;

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final groups = ref.watch(_emojiGroupsProvider).valueOrNull;
    if (groups == null || groups.isEmpty) {
      return const Center(child: Text(_noData, textAlign: TextAlign.center));
    }
    final group = groups.contains(_group) ? _group! : groups.first;
    final tone = widget.pad.settings.skinTone;
    final emoji = applySkinTone(
      ref.watch(_emojiProvider(group)).valueOrNull ?? const [],
      tone,
    );
    return Column(
      children: [
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            children: [
              PopupMenuButton<int>(
                tooltip: 'Skin tone',
                onSelected: (value) => widget.pad.onSettings(
                  widget.pad.settings.copyWith(
                    skinTone: () => value == 0 ? null : value,
                  ),
                ),
                itemBuilder: (context) => [
                  const PopupMenuItem(value: 0, child: Text('\u270B Default')),
                  for (final value in skinTones)
                    PopupMenuItem(
                      value: value,
                      child: Text('\u270B${String.fromCharCode(value)}'),
                    ),
                ],
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Text(
                    tone == null ? '\u270B' : '\u270B${String.fromCharCode(tone)}',
                  ),
                ),
              ),
              for (final name in groups)
                Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: ChoiceChip(
                    label: Text(name),
                    selected: name == group,
                    onSelected: (_) => setState(() => _group = name),
                  ),
                ),
            ],
          ),
        ),
        Expanded(child: widget.pad.grid(emoji.length, (i) => emoji[i])),
      ],
    );
  }
}
