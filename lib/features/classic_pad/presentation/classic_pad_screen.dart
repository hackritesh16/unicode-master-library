import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/theme/unicode_fonts.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/unicode/code_point.dart';
import '../../../providers/unicode_library_provider.dart';
import '../../../services/library_storage_service.dart';
import '../../../services/share_service.dart';
import '../../../shared/widgets/glass_widgets.dart';
import '../data/pad_store.dart';
import '../domain/pad_logic.dart';
import 'native_unicode_editor.dart';
import 'pad_detail_sheet.dart';
import 'pad_tabs.dart';

enum _Menu {
  convert,
  newSession,
  sessions,
  options,
  version,
  export,
  import,
  clearRecent,
}

/// UnicodePad-style editor: edit box, button row and character tabs.
class ClassicPadScreen extends ConsumerStatefulWidget {
  const ClassicPadScreen({super.key});

  @override
  ConsumerState<ClassicPadScreen> createState() => _ClassicPadScreenState();
}

class _ClassicPadScreenState extends ConsumerState<ClassicPadScreen>
    with SingleTickerProviderStateMixin {
  final _controller = UnicodeTextEditingController();
  final _history = PadHistory();
  late final _tabController = TabController(length: 6, vsync: this);
  PadStore? _store;
  LibraryStorageService? _library;
  PadSettings _settings = const PadSettings();
  List<String> _recents = const [];
  String _lastText = '';
  int _lastCursor = 0;
  bool _restoring = false;
  int? _jumpCodePoint;
  int _jumpToken = 0;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onChanged);
    _load();
  }

  Future<void> _load() async {
    final preferences = await SharedPreferences.getInstance();
    if (!mounted) return;
    final store = PadStore(preferences);
    _restoring = true;
    _controller.value = _valueOf(PadText(store.current, store.current.length));
    _restoring = false;
    setState(() {
      _store = store;
      _library = LibraryStorageService(preferences);
      _settings = store.settings;
      _controller.useDeviceFont = _settings.useDeviceFont;
      _recents = store.recents;
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _controller.dispose();
    super.dispose();
  }

  TextEditingValue _valueOf(PadText value) => TextEditingValue(
        text: value.text,
        selection: TextSelection.collapsed(offset: value.cursor),
      );

  PadText get _current {
    final offset = _controller.selection.end;
    return PadText(
      _controller.text,
      offset < 0 ? _controller.text.length : offset,
    );
  }

  void _onChanged() {
    final now = _current;
    if (now.text != _lastText) {
      if (!_restoring) _history.record(PadText(_lastText, _lastCursor));
      _store?.saveCurrent(now.text);
      setState(() {});
    }
    _lastText = now.text;
    _lastCursor = now.cursor;
  }

  void _restore(PadText? value) {
    if (value == null) return;
    _restoring = true;
    _controller.value = _valueOf(value);
    _restoring = false;
    setState(() {});
  }

  void _insert(String value) {
    final selection = _controller.selection;
    _controller.value = _valueOf(
      insertText(_controller.text, selection.start, selection.end, value),
    );
  }

  Future<void> _pick(String value) async {
    _insert(value);
    await _store?.addRecent(value);
    if (mounted) setState(() => _recents = _store?.recents ?? const []);
  }

  void _backspace() {
    final selection = _controller.selection;
    _controller.value = _valueOf(
      backspaceText(
        _controller.text,
        selection.start,
        selection.end,
        byGrapheme: _settings.byGrapheme,
      ),
    );
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text;
    if (text != null && text.isNotEmpty) _insert(text);
  }

  Future<void> _copy(String value, [String message = 'Copied']) async {
    await Clipboard.setData(ClipboardData(text: value));
    await _library?.addHistory(kind: 'text', title: 'Copied', content: value);
    _toast(message);
  }

  Future<void> _share() async {
    final text = _controller.text;
    await _library?.addHistory(kind: 'text', title: 'Shared', content: text);
    await ShareService.shareText(text);
  }

  Future<void> _favorite(String value) async {
    final added = await _library?.toggleFavorite(
      kind: 'character',
      title: formatCodePointSequence(value.runes),
      content: value,
    );
    if (mounted) setState(() {});
    _toast(added == true ? 'Added to favorites' : 'Removed from favorites');
  }

  Future<Map<String, Object?>?> _lookup(String value) async {
    if (value.runes.length != 1) return null;
    try {
      final library = await ref.read(unicodeLibraryRepositoryProvider.future);
      return await library.detail(value.runes.first);
    } catch (_) {
      // Without the Unicode data the sheet still shows the encodings.
      return null;
    }
  }

  Future<String> _describe(String value) async {
    final name = (await _lookup(value))?['name'] as String?;
    return name ?? formatCodePointSequence(value.runes);
  }

  void _showInList(int codePoint) {
    setState(() {
      _jumpCodePoint = codePoint;
      _jumpToken++;
    });
    // Tab order: Recent (0), Favorite (1), List (2), Find (3), Input (4), Emoji (5).
    _tabController.animateTo(2);
  }

  Future<void> _detail(String value) async {
    final detail = await _lookup(value);
    if (!mounted) return;
    final canJump =
        value.runes.length == 1 && isUnicodeScalar(value.runes.first);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheet) => PadDetailSheet(
        value: value,
        detail: detail,
        useDeviceFont: _settings.useDeviceFont,
        useNativeGlyph: _settings.nativeEditor,
        onInsert: () {
          Navigator.pop(sheet);
          _pick(value);
        },
        onCopy: () {
          Navigator.pop(sheet);
          _copy(value);
        },
        onFavorite: () {
          Navigator.pop(sheet);
          _favorite(value);
        },
        onShowInList: canJump
            ? () {
                Navigator.pop(sheet);
                _showInList(value.runes.first);
              }
            : null,
      ),
    );
  }

  /// Details of the character just before the caret.
  void _detailAtCaret() {
    final now = _current;
    final before = now.text.substring(0, now.cursor);
    if (before.isEmpty) {
      _toast('Put the cursor after a character first');
      return;
    }
    _detail(String.fromCharCode(before.runes.last));
  }

  Future<void> _applySettings(PadSettings value) async {
    _controller.useDeviceFont = value.useDeviceFont;
    setState(() => _settings = value);
    await _store?.saveSettings(value);
  }

  Future<T?> _choose<T>(String title, List<(String, T)> choices) =>
      showModalBottomSheet<T>(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        builder: (context) => SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.7,
            ),
            child: ListView(
              shrinkWrap: true,
              children: [
                ListTile(
                  title: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                for (final (label, value) in choices)
                  ListTile(
                    title: Text(label, maxLines: 2),
                    onTap: () => Navigator.pop(context, value),
                  ),
              ],
            ),
          ),
        ),
      );

  /// Converts the selection, or the whole text when nothing is selected.
  Future<void> _convert() async {
    final selection = _controller.selection;
    final conversion = await _choose<PadConversion>(
      'Convert',
      [for (final c in PadConversion.values) (c.label, c)],
    );
    if (conversion == null || !mounted) return;
    final text = _controller.text;
    final partial = selection.isValid && !selection.isCollapsed;
    final start = partial ? selection.start : 0;
    final end = partial ? selection.end : text.length;
    try {
      final result = convertText(text.substring(start, end), conversion);
      _controller.value = _valueOf(insertText(text, start, end, result));
    } on FormatException {
      _toast('The text is not in the right form for this conversion');
    }
  }

  Future<void> _newSession() async {
    await _store?.archive(_controller.text);
    if (!mounted) return;
    _controller.value = _valueOf(const PadText('', 0));
    _history.clear();
    setState(() {});
  }

  Future<void> _openSession() async {
    final sessions = _store?.sessions ?? const <String>[];
    if (sessions.isEmpty) {
      _toast('No earlier sessions yet');
      return;
    }
    final chosen = await _choose<String>(
      'Earlier sessions',
      [for (final s in sessions) (s, s)],
    );
    if (chosen == null) return;
    await _store?.removeSession(chosen);
    await _newSession();
    if (mounted) _controller.value = _valueOf(PadText(chosen, chosen.length));
    _history.clear();
  }

  Future<void> _options() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) {
          void update(PadSettings value) {
            _applySettings(value);
            setSheetState(() {});
          }

          Widget toggle(String label, bool on, PadSettings Function(bool) set) =>
              SwitchListTile(
                title: Text(label),
                value: on,
                onChanged: (value) => update(set(value)),
              );

          return SafeArea(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  ListTile(
                    title: Text('Columns: ${_settings.columns}'),
                    subtitle: Slider(
                      min: 4,
                      max: 16,
                      divisions: 12,
                      value: _settings.columns.clamp(4, 16).toDouble(),
                      onChanged: (v) =>
                          update(_settings.copyWith(columns: v.round())),
                    ),
                  ),
                  ListTile(
                    title: Text('Text size: ${_settings.textSize.round()}'),
                    subtitle: Slider(
                      min: 12,
                      max: 64,
                      divisions: 26,
                      value: _settings.textSize,
                      onChanged: (v) =>
                          update(_settings.copyWith(textSize: v)),
                    ),
                  ),
                  toggle(
                    'List with names',
                    _settings.listMode,
                    (v) => _settings.copyWith(listMode: v),
                  ),
                  toggle(
                    'Clear button',
                    _settings.clearButton,
                    (v) => _settings.copyWith(clearButton: v),
                  ),
                  toggle(
                    'Hide system keyboard',
                    _settings.noKeyboard,
                    (v) => _settings.copyWith(noKeyboard: v),
                  ),
                  toggle(
                    'Delete whole grapheme clusters',
                    _settings.byGrapheme,
                    (v) => _settings.copyWith(byGrapheme: v),
                  ),
                  toggle(
                    'Native Android editor (no boxes)',
                    _settings.nativeEditor,
                    (v) => _settings.copyWith(nativeEditor: v),
                  ),
                  toggle(
                    'Multiline editor',
                    _settings.multiline,
                    (v) => _settings.copyWith(multiline: v),
                  ),
                  toggle(
                    'Use phone theme font (may show boxes)',
                    _settings.useDeviceFont,
                    (v) => _settings.copyWith(useDeviceFont: v),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _version() async {
    var versions = <String>[];
    try {
      final library = await ref.read(unicodeLibraryRepositoryProvider.future);
      versions = await library.availableAgeVersions();
    } catch (_) {
      _toast('Unicode data is needed for the version filter');
    }
    if (!mounted) return;
    final chosen = await _choose<String>('Show characters up to', [
      ('Latest (all)', ''),
      for (final v in versions.reversed) ('Unicode $v', v),
    ]);
    if (chosen == null) return;
    await _applySettings(
      _settings.copyWith(maxAge: () => chosen.isEmpty ? null : chosen),
    );
  }

  Future<void> _import() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    try {
      await _store?.importJson(data?.text ?? '');
    } on FormatException {
      _toast('The clipboard does not hold a Classic Pad export');
      return;
    }
    if (!mounted) return;
    setState(() {
      _settings = _store?.settings ?? _settings;
      _recents = _store?.recents ?? _recents;
    });
    _toast('Imported and merged');
  }

  Future<void> _onMenu(_Menu item) async {
    switch (item) {
      case _Menu.convert:
        await _convert();
      case _Menu.newSession:
        await _newSession();
      case _Menu.sessions:
        await _openSession();
      case _Menu.options:
        await _options();
      case _Menu.version:
        await _version();
      case _Menu.export:
        final data = _store?.exportJson();
        if (data == null) return;
        await Clipboard.setData(ClipboardData(text: data));
        _toast('Data copied. Paste it somewhere safe.');
      case _Menu.import:
        await _import();
      case _Menu.clearRecent:
        await _store?.clearRecents();
        if (mounted) setState(() => _recents = const []);
    }
  }

  @override
  Widget build(BuildContext context) {
    final favorites = [
      for (final e in _library?.getFavorites() ?? const <LibraryEntry>[])
        if (e.kind == 'character') e.content,
    ];
    final pad = PadTabContext(
      settings: _settings,
      onInsert: _pick,
      onDetail: _detail,
      onSettings: _applySettings,
      describe: _describe,
    );
    final empty = _controller.text.isEmpty;
    return Scaffold(
      appBar: GlassAppBar(
          title: const Text('Classic Pad'),
          actions: [
            IconButton(
              tooltip: 'Undo',
              onPressed: _history.canUndo
                  ? () => _restore(_history.undo(_current))
                  : null,
              icon: const Icon(Icons.undo_rounded),
            ),
            IconButton(
              tooltip: 'Redo',
              onPressed: _history.canRedo
                  ? () => _restore(_history.redo(_current))
                  : null,
              icon: const Icon(Icons.redo_rounded),
            ),
            PopupMenuButton<_Menu>(
              onSelected: _onMenu,
              itemBuilder: (context) => const [
                PopupMenuItem(value: _Menu.convert, child: Text('Convert')),
                PopupMenuItem(
                  value: _Menu.newSession,
                  child: Text('New session'),
                ),
                PopupMenuItem(value: _Menu.sessions, child: Text('Sessions')),
                PopupMenuItem(value: _Menu.options, child: Text('Pad options')),
                PopupMenuItem(
                  value: _Menu.version,
                  child: Text('Unicode version'),
                ),
                PopupMenuItem(value: _Menu.export, child: Text('Export data')),
                PopupMenuItem(
                  value: _Menu.import,
                  child: Text('Import from clipboard'),
                ),
                PopupMenuItem(
                  value: _Menu.clearRecent,
                  child: Text('Clear recent'),
                ),
              ],
            ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
                child: GlassSurface(
                  blurEnabled: false,
                  padding: const EdgeInsets.fromLTRB(12, 8, 4, 2),
                  radius: AppSpacing.radiusCard,
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: NativeUnicodeEditor(
                              fieldKey: const Key('pad-editor'),
                              controller: _controller,
                              textSize: _settings.textSize,
                              textColor:
                                  Theme.of(context).colorScheme.onSurface,
                              underlineColor:
                                  Theme.of(context).colorScheme.primary,
                              hintText: '',
                              multiline: _settings.multiline,
                              noKeyboard: _settings.noKeyboard,
                              useDeviceFont: _settings.useDeviceFont,
                              useNative: _settings.nativeEditor,
                            ),
                          ),
                          if (_settings.clearButton)
                            IconButton(
                              tooltip: 'Clear',
                              onPressed: empty ? null : _controller.clear,
                              icon: const Icon(Icons.clear_rounded),
                            ),
                          IconButton(
                            tooltip: 'Backspace',
                            onPressed: empty ? null : _backspace,
                            icon: const Icon(Icons.backspace_outlined),
                          ),
                        ],
                      ),
                      const Divider(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          TextButton(
                            onPressed: _paste,
                            child: const Text('PASTE'),
                          ),
                          TextButton(
                            onPressed: _detailAtCaret,
                            child: const Text('DETAIL'),
                          ),
                          TextButton(
                            onPressed:
                                empty ? null : () => _copy(_controller.text),
                            child: const Text('COPY'),
                          ),
                          TextButton(
                            onPressed: empty ? null : _share,
                            child: const Text('SHARE'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              TabBar(
                controller: _tabController,
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                tabs: const [
                  Tab(text: 'Recent'),
                  Tab(text: 'Favorite'),
                  Tab(text: 'List'),
                  Tab(text: 'Find'),
                  Tab(text: 'Input'),
                  Tab(text: 'Emoji'),
                ],
              ),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    pad.grid(
                      _recents.length,
                      (i) => _recents[i],
                      emptyText: 'Characters you insert show up here.',
                    ),
                    pad.grid(
                      favorites.length,
                      (i) => favorites[i],
                      emptyText: 'Long press a character to add a favorite.',
                    ),
                    BlockTab(
                      pad: pad,
                      targetCodePoint: _jumpCodePoint,
                      jumpToken: _jumpToken,
                    ),
                    FindTab(pad: pad),
                    CodeInputTab(pad: pad),
                    EmojiTab(pad: pad),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
  }
}
