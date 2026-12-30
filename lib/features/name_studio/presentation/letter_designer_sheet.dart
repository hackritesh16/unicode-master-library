import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/text_design/graphemes.dart';
import '../../../core/text_design/name_blueprint.dart';
import '../../../core/text_design/pro_name_engine.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/unicode_fonts.dart';
import '../../../services/library_storage_service.dart';
import '../../../services/share_service.dart';
import '../../../shared/widgets/combining_mark_glyph.dart';
import '../../../shared/widgets/glass_widgets.dart';
import '../../classic_pad/presentation/native_unicode_editor.dart';

/// Interactive per-letter designer for **both** Pro/Normal Bio and **Free Fire**
/// Name Studio. Tap any letter to swap its Unicode lookalike from the curated
/// or **Advanced Unicode Mode** pool, attach underlines/marks, wrap in hero
/// boxes or Free Fire frames/badges, and insert `U+3164` invisible spaces.
Future<void> showLetterDesignerSheet(
  BuildContext context, {
  required String initialName,
  bool freeFireMode = false,
  bool advancedUnicode = false,
  bool strictLimit = true,
  VoidCallback? onRequestScan,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _LetterDesignerSheet(
      initialName: initialName,
      freeFireMode: freeFireMode,
      initialAdvancedUnicode: advancedUnicode,
      initialStrictLimit: strictLimit,
      onRequestScan: onRequestScan,
    ),
  );
}

class _LetterDesignerSheet extends StatefulWidget {
  const _LetterDesignerSheet({
    required this.initialName,
    required this.freeFireMode,
    required this.initialAdvancedUnicode,
    required this.initialStrictLimit,
    this.onRequestScan,
  });

  final String initialName;
  final bool freeFireMode;
  final bool initialAdvancedUnicode;
  final bool initialStrictLimit;
  final VoidCallback? onRequestScan;

  @override
  State<_LetterDesignerSheet> createState() => _LetterDesignerSheetState();
}

class _LetterDesignerSheetState extends State<_LetterDesignerSheet> {
  late List<StyledLetter> _letters;
  final List<List<StyledLetter>> _undoStack = [];
  final _tagController = TextEditingController();
  final _scrollController = ScrollController();
  int _selectedIndex = 0;
  String _prefix = '';
  String _suffix = '';
  late bool _advancedUnicode;
  late bool _strictLimit;

  @override
  void initState() {
    super.initState();
    _advancedUnicode = widget.initialAdvancedUnicode;
    _strictLimit = widget.initialStrictLimit;
    final seedName = widget.initialName.trim().isEmpty
        ? (widget.freeFireMode ? 'King' : 'Ritesh')
        : widget.initialName.trim();
    _letters = _fromText(seedName);
    if (_advancedUnicode) {
      widget.onRequestScan?.call();
    }
  }

  @override
  void dispose() {
    _tagController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  List<StyledLetter> _fromText(String text) => [
        for (final g in splitGraphemes(text))
          StyledLetter(original: g, display: g),
      ];

  String get _output {
    final tag = _tagController.text.trim();
    final floating = widget.freeFireMode || tag.isEmpty
        ? ''
        : '${BlueprintPools.toFloatingTag(tag)} ';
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

  void _insertSymbolAtEnd(String value) {
    _pushUndo();
    setState(() {
      _letters = [
        ..._letters,
        StyledLetter(original: value, display: value),
      ];
      _selectedIndex = _letters.length - 1;
    });
  }

  void _undo() {
    if (_undoStack.isEmpty) return;
    setState(() => _letters = _undoStack.removeLast());
  }

  void _reset() {
    _pushUndo();
    final seedName = widget.initialName.trim().isEmpty
        ? (widget.freeFireMode ? 'King' : 'Ritesh')
        : widget.initialName.trim();
    setState(() {
      _letters = _fromText(seedName);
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
      title: widget.initialName.trim().isEmpty
          ? 'Custom name'
          : widget.initialName.trim(),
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
      title: widget.initialName.trim().isEmpty
          ? 'Custom name'
          : widget.initialName.trim(),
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
    final idx =
        _letters.isEmpty ? 0 : _selectedIndex.clamp(0, _letters.length - 1);
    final selected = _letters.isEmpty ? null : _letters[idx];
    final bmpOnly = widget.freeFireMode && _strictLimit;
    final twins = selected == null
        ? const <String>[]
        : BlueprintPools.twinsFor(
            selected.original,
            advanced: _advancedUnicode,
            bmpOnly: bmpOnly,
          );
    final shownTwins = _advancedUnicode ? twins : twins.take(28).toList();
    final slots = freeFireSlotCount(_output);
    final fitsFf = slots <= freeFireMaxSlots;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.90,
        ),
        child: SingleChildScrollView(
          controller: _scrollController,
          primary: false,
          physics: const ClampingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.freeFireMode
                          ? 'Free Fire Letter Studio'
                          : 'Letter-by-Letter Studio',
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
              // Live native Android Minikin preview (1 static view — zero lag).
              GlassSurface(
                blurEnabled: false,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                child: NativeUnicodeText(
                  text: _output,
                  fontSize: 26,
                  maxLines: 3,
                  color: colorScheme.onSurface,
                ),
              ),
              if (widget.freeFireMode) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    StatusPill(
                      label: '$slots / $freeFireMaxSlots Free Fire slots',
                      color: fitsFf ? AppAccents.emerald : colorScheme.error,
                      icon: fitsFf
                          ? Icons.check_circle_rounded
                          : Icons.warning_amber_rounded,
                    ),
                    const Spacer(),
                    Text(
                      bmpOnly ? '1-slot BMP pool' : 'All Unicode pool',
                      style: TextStyle(
                        fontSize: 11,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ],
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
              const SizedBox(height: 8),
              SwitchListTile(
                key: const Key('letter-studio-advanced-switch'),
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: const Text('Advanced Unicode Mode'),
                subtitle: Text(
                  _advancedUnicode
                      ? 'Showing ${shownTwins.length} variations for selected letter'
                      : 'Enable to unlock all lookalike alphabet variations',
                  style: TextStyle(fontSize: 11, color: secondary),
                ),
                value: _advancedUnicode,
                onChanged: (v) {
                  setState(() => _advancedUnicode = v);
                  if (v) widget.onRequestScan?.call();
                },
              ),
              if (widget.freeFireMode)
                SwitchListTile(
                  key: const Key('letter-studio-bmp-switch'),
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: const Text('Strict 1-slot BMP variations'),
                  subtitle: Text(
                    'Turn OFF to include 2-slot symbols & math bold fonts',
                    style: TextStyle(fontSize: 11, color: secondary),
                  ),
                  value: _strictLimit,
                  onChanged: (v) => setState(() => _strictLimit = v),
                ),
              const SizedBox(height: 8),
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
                primary: false,
                child: Row(
                  children: [
                    for (var i = 0; i < _letters.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          key: Key('letter-chip-$i'),
                          label: Text(
                            _letters[i].original == ' '
                                ? '␣'
                                : _letters[i].original == freeFireInvisibleSpace
                                    ? 'ㅤ'
                                    : _letters[i].display,
                            style: unicodeTextStyle(
                              fontSize: 18,
                              color: colorScheme.onSurface,
                              fallback:
                                  fallbackForCluster(_letters[i].display),
                            ),
                          ),
                          selected: i == idx,
                          onSelected: (_) =>
                              setState(() => _selectedIndex = i),
                        ),
                      ),
                    if (widget.freeFireMode) ...[
                      ActionChip(
                        key: const Key('letter-add-ff-space'),
                        label: const Text('+ U+3164'),
                        onPressed: () =>
                            _insertSymbolAtEnd(freeFireInvisibleSpace),
                      ),
                      const SizedBox(width: 6),
                      ActionChip(
                        label: const Text('+ U+2800'),
                        onPressed: () =>
                            _insertSymbolAtEnd(freeFireBrailleSpace),
                      ),
                    ],
                  ],
                ),
              ),
              if (selected != null) ...[
                const SizedBox(height: 14),
                Text(
                  'LOOKALIKE VARIATIONS (${shownTwins.length})',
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
                    for (final twin in shownTwins)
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
                        label: CombiningMarkGlyph(
                          value: u,
                          size: 22,
                          color: colorScheme.onSurface,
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
                        label: CombiningMarkGlyph(
                          value: m,
                          size: 22,
                          color: colorScheme.onSurface,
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
              if (!widget.freeFireMode) ...[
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
              ],
              const SizedBox(height: 10),
              Text(
                widget.freeFireMode
                    ? 'FREE FIRE FRAMES & BADGES'
                    : 'QUICK RAILS & EMOJI ANCHORS',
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
                children: widget.freeFireMode
                    ? [
                        for (final (l, r, label) in const [
                          ('꧁༒', '༒꧂', '꧁༒ ༒꧂'),
                          ('꧁☆☬', '☬☆꧂', '꧁☆☬ ☬☆꧂'),
                          ('ঔৣ☬', '☬ঔৣ', 'ঔৣ☬ ☬ঔৣ'),
                          ('『ᴾᴿᴼ』', '࿐', '『ᴾᴿᴼ』 ࿐'),
                          ('亗ㅤ', 'ツㅤ亗', '亗ㅤ ツㅤ亗'),
                          ('么ㅤ', 'ㅤ么', '么ㅤ ㅤ么'),
                          ('ᶠᶠㅤ', 'ㅤ࿐', 'ᶠᶠㅤ ㅤ࿐'),
                          ('◥', '◤', '◥ ◤'),
                          ('༺', '༻', '༺ ༻'),
                          ('×͜×', 'ツ', '×͜× ツ'),
                          ('☠︎', '☠︎', '☠︎ ☠︎'),
                          ('★彡', '彡★', '★彡 彡★'),
                          ('꧁𖤍𖤓', '𖤓𖤍꧂', '꧁𖤍𖤓 𖤓𖤍꧂'),
                        ])
                          ActionChip(
                            label: Text(label),
                            onPressed: () => setState(() {
                              _prefix = l;
                              _suffix = r;
                            }),
                          ),
                        for (final badge in const [
                          'ᴮᴼˢˢ',
                          '⁹⁹',
                          'ツ',
                          '᭄',
                          '࿐',
                          '╰⁔╯₄₇',
                          '→➈',
                          '፝֟፝֟',
                          '🅥',
                        ])
                          ActionChip(
                            label: Text('+ $badge'),
                            onPressed: () =>
                                setState(() => _suffix = '$badge$_suffix'),
                          ),
                        ActionChip(
                          label: const Text('Clear frame'),
                          onPressed: () => setState(() {
                            _prefix = '';
                            _suffix = '';
                          }),
                        ),
                      ]
                    : [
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
