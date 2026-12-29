import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/text_design/graphemes.dart';
import '../../../core/text_design/name_blueprint.dart';
import '../../../core/theme/unicode_fonts.dart';
import '../../../services/library_storage_service.dart';
import '../../../services/share_service.dart';
import '../../../shared/widgets/glass_widgets.dart';
import '../../classic_pad/presentation/native_unicode_editor.dart';

/// Interactive per-letter designer: tap any letter to swap its Unicode
/// lookalike, attach a connected underline (`꯭`/`᤻`/`̲`), add an arrow/accent
/// mark (`⃪`/`⃮`/`⃩`/`͓`/`̽`), or wrap it in a hero box (`[K]`, `〖R〗`).
Future<void> showLetterDesignerSheet(
  BuildContext context, {
  required String initialName,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _LetterDesignerSheet(initialName: initialName),
  );
}

class _LetterDesignerSheet extends StatefulWidget {
  const _LetterDesignerSheet({required this.initialName});

  final String initialName;

  @override
  State<_LetterDesignerSheet> createState() => _LetterDesignerSheetState();
}

class _LetterDesignerSheetState extends State<_LetterDesignerSheet> {
  late List<StyledLetter> _letters;
  final List<List<StyledLetter>> _undoStack = [];
  final _tagController = TextEditingController();
  int _selectedIndex = 0;
  String _prefix = '';
  String _suffix = '';

  @override
  void initState() {
    super.initState();
    _letters = _fromText(widget.initialName.trim().isEmpty ? 'Ritesh' : widget.initialName.trim());
  }

  @override
  void dispose() {
    _tagController.dispose();
    super.dispose();
  }

  List<StyledLetter> _fromText(String text) => [
        for (final g in splitGraphemes(text))
          StyledLetter(original: g, display: g),
      ];

  String get _output {
    final tag = _tagController.text.trim();
    final floating = tag.isEmpty ? '' : '${BlueprintPools.toFloatingTag(tag)} ';
    final core = _letters.map((l) => l.render()).join();
    return '$_prefix$floating$core$_suffix';
  }

  void _pushUndo() {
    _undoStack.add(List<StyledLetter>.from(_letters));
    if (_undoStack.length > 40) _undoStack.removeAt(0);
  }

  void _updateSelected(StyledLetter Function(StyledLetter current) transform) {
    if (_letters.isEmpty) return;
    final idx = _selectedIndex.clamp(0, _letters.length - 1);
    _pushUndo();
    setState(() {
      _letters = [
        for (var i = 0; i < _letters.length; i++)
          i == idx ? transform(_letters[i]) : _letters[i],
      ];
    });
  }

  void _undo() {
    if (_undoStack.isEmpty) return;
    setState(() => _letters = _undoStack.removeLast());
  }

  void _reset() {
    _pushUndo();
    setState(() {
      _letters = _fromText(
        widget.initialName.trim().isEmpty ? 'Ritesh' : widget.initialName.trim(),
      );
      _prefix = '';
      _suffix = '';
      _tagController.clear();
    });
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: _output));
    final prefs = await SharedPreferences.getInstance();
    await LibraryStorageService(prefs).addHistory(
      kind: 'name-design',
      title: widget.initialName.trim().isEmpty ? 'Custom name' : widget.initialName.trim(),
      content: _output,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Copied')),
    );
  }

  Future<void> _saveFavorite() async {
    final prefs = await SharedPreferences.getInstance();
    await LibraryStorageService(prefs).addFavorite(
      kind: 'name-design',
      title: widget.initialName.trim().isEmpty ? 'Custom name' : widget.initialName.trim(),
      content: _output,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Saved to Library')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final secondary = colorScheme.onSurface.withValues(alpha: 0.7);
    final idx = _letters.isEmpty ? 0 : _selectedIndex.clamp(0, _letters.length - 1);
    final selected = _letters.isEmpty ? null : _letters[idx];
    final twins = selected == null
        ? const <String>[]
        : BlueprintPools.twinsFor(selected.original);

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.88,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Letter-by-Letter Studio',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Undo',
                    onPressed: _undoStack.isEmpty ? null : _undo,
                    icon: const Icon(Icons.undo_rounded),
                  ),
                  IconButton(
                    tooltip: 'Reset',
                    onPressed: _reset,
                    icon: const Icon(Icons.restart_alt_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // Live native Android Minikin preview (1 static view — zero scroll lag).
              GlassSurface(
                blurEnabled: false,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                child: NativeUnicodeText(
                  text: _output,
                  fontSize: 26,
                  maxLines: 3,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _copy,
                      icon: const Icon(Icons.copy_rounded, size: 18),
                      label: const Text('Copy'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: _saveFavorite,
                    icon: const Icon(Icons.bookmark_add_outlined, size: 18),
                    label: const Text('Save'),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: 'Share',
                    onPressed: () => ShareService.shareText(_output),
                    icon: const Icon(Icons.share_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                'TAP A LETTER TO DECORATE',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: secondary,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.1,
                    ),
              ),
              const SizedBox(height: 6),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (var i = 0; i < _letters.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          key: Key('letter-chip-$i'),
                          label: Text(
                            _letters[i].original == ' ' ? '␣' : _letters[i].display,
                            style: unicodeTextStyle(
                              fontSize: 18,
                              color: colorScheme.onSurface,
                              fallback: fallbackForCluster(_letters[i].display),
                            ),
                          ),
                          selected: i == idx,
                          onSelected: (_) => setState(() => _selectedIndex = i),
                        ),
                      ),
                  ],
                ),
              ),
              if (selected != null) ...[
                const SizedBox(height: 14),
                Text(
                  'LOOKALIKE TWINS',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: secondary,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.1,
                      ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    for (final twin in twins.take(24))
                      ChoiceChip(
                        label: Text(
                          twin,
                          style: unicodeTextStyle(
                            fontSize: 18,
                            color: colorScheme.onSurface,
                            fallback: fallbackForCluster(twin),
                          ),
                        ),
                        selected: selected.display == twin,
                        onSelected: (_) => _updateSelected(
                          (l) => l.copyWith(display: twin),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'UNDERLINE / BASELINE',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: secondary,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.1,
                      ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  children: [
                    ChoiceChip(
                      label: const Text('None'),
                      selected: selected.underline.isEmpty,
                      onSelected: (_) => _updateSelected(
                        (l) => l.copyWith(underline: ''),
                      ),
                    ),
                    for (final u in BlueprintPools.underlines)
                      ChoiceChip(
                        label: Text(
                          '\u25CC$u',
                          style: unicodeTextStyle(
                            fontSize: 18,
                            color: colorScheme.onSurface,
                            fallback: fallbackForCluster(u),
                          ),
                        ),
                        selected: selected.underline == u,
                        onSelected: (_) => _updateSelected(
                          (l) => l.copyWith(underline: u),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'ARROW / ACCENT MARK',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: secondary,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.1,
                      ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    ChoiceChip(
                      label: const Text('None'),
                      selected: selected.mark.isEmpty,
                      onSelected: (_) => _updateSelected(
                        (l) => l.copyWith(mark: ''),
                      ),
                    ),
                    for (final m in BlueprintPools.accents)
                      ChoiceChip(
                        label: Text(
                          '\u25CC$m',
                          style: unicodeTextStyle(
                            fontSize: 18,
                            color: colorScheme.onSurface,
                            fallback: fallbackForCluster(m),
                          ),
                        ),
                        selected: selected.mark == m,
                        onSelected: (_) => _updateSelected(
                          (l) => l.copyWith(mark: m),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'HERO BOX',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: secondary,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.1,
                      ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    ChoiceChip(
                      label: const Text('None'),
                      selected: selected.boxLeft.isEmpty,
                      onSelected: (_) => _updateSelected(
                        (l) => l.copyWith(boxLeft: '', boxRight: ''),
                      ),
                    ),
                    for (final (left, right) in BlueprintPools.heroBoxes)
                      ChoiceChip(
                        label: Text('$left$right'),
                        selected: selected.boxLeft == left,
                        onSelected: (_) => _updateSelected(
                          (l) => l.copyWith(boxLeft: left, boxRight: right),
                        ),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 14),
              TextField(
                controller: _tagController,
                maxLength: 14,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Floating tag above line (optional)',
                  hintText: 'e.g. cute, king, i m',
                  counterText: '',
                  isDense: true,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'QUICK RAILS & EMOJI ANCHORS',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: secondary,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.1,
                    ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  ActionChip(
                    label: const Text('⦁⎯⎯ '),
                    onPressed: () => setState(() {
                      _prefix = '⦁⎯⎯ ';
                      _suffix = ' ⎯⎯⦁';
                    }),
                  ),
                  ActionChip(
                    label: const Text('★――→ '),
                    onPressed: () => setState(() {
                      _prefix = '★――→ ';
                      _suffix = ' ←――★';
                    }),
                  ),
                  ActionChip(
                    label: const Text('⦁⎯\u0305\u0332 '),
                    onPressed: () => setState(() {
                      _prefix = '⦁⎯\u0305\u0332 ';
                      _suffix = ' ⎯\u0305\u0332⦁';
                    }),
                  ),
                  ActionChip(
                    label: const Text('꧁༺ ༻꧂'),
                    onPressed: () => setState(() {
                      _prefix = '꧁༺ ';
                      _suffix = ' ༻꧂';
                    }),
                  ),
                  ActionChip(
                    label: const Text('Clear rails'),
                    onPressed: () => setState(() {
                      _prefix = '';
                      _suffix = '';
                    }),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
