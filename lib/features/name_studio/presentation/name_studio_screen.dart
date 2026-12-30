import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/text_design/advanced_unicode_scanner.dart';
import '../../../core/text_design/combining_marks.dart' show renderingDisclaimer;
import '../../../core/text_design/design_engine.dart';
import '../../../core/text_design/design_themes.dart';
import '../../../core/text_design/design_types.dart';
import '../../../core/text_design/emoji_catalog.dart';
import '../../../core/text_design/graphemes.dart';
import '../../../core/text_design/lookalikes.dart';
import '../../../core/text_design/name_blueprint.dart';
import '../../../core/text_design/pro_name_engine.dart';
import '../../../core/text_design/smart_query_parser.dart';
import '../../../core/text_design/text_fonts.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/unicode_fonts.dart';
import '../../../providers/unicode_db_provider.dart';
import '../../../services/export_formats.dart';
import '../../../services/library_storage_service.dart';
import '../../../services/share_service.dart';
import '../../../shared/widgets/fast_scroll_overlay.dart';
import '../../../shared/widgets/glass_widgets.dart';
import '../../symbols/presentation/add_to_collection_sheet.dart';
import 'design_card.dart';
import 'letter_designer_sheet.dart';

/// Name Studio: turns a name into many decorated Unicode designs, or into
/// every single font style.
class NameStudioScreen extends ConsumerStatefulWidget {
  const NameStudioScreen({super.key, this.initialName = 'Sefali', this.seed});

  final String initialName;

  /// Fixed seed so the designs are reproducible (used by tests).
  final int? seed;

  @override
  ConsumerState<NameStudioScreen> createState() => _NameStudioScreenState();
}

class _NameStudioScreenState extends ConsumerState<NameStudioScreen> {
  static const _designKind = 'name-design';
  static const _styleKind = 'name-style';

  late final TextEditingController _controller;
  final _customEmojiController = TextEditingController();
  final _floatingTagController = TextEditingController();

  // Separate ScrollControllers preserve each section's exact scroll offset
  // independently and avoid sharing the root PrimaryScrollController.
  final _normalScroll = ScrollController();
  final _proBioScroll = ScrollController();
  final _freeFireScroll = ScrollController();
  final _fontStylesScroll = ScrollController();

  int _mode = 0; // 0 = designs, 1 = font styles
  NameStudioMode _styleMode = NameStudioMode.normal;
  FreeFireStyle _ffStyle = FreeFireStyle.all;
  FreeFireLetterStyle _ffLetterStyle = FreeFireLetterStyle.auto;
  bool _ffStrictLimit = true;
  bool _ffAdvancedUnicode = false;
  bool _proAdvancedUnicode = false;
  bool _normalAdvancedUnicode = false;
  bool _ffMegaDecorative = false;
  bool _proMegaDecorative = false;
  bool _normalMegaDecorative = false;
  bool _customizeExpanded = false;
  bool _optionsExpanded = false;
  BlueprintPreset? _proPreset;
  LookalikeFamily? _proFamily;
  bool _nativeCardPreview = false;
  String? _themeId;
  int _count = 20;
  final Set<String> _fontIds = {};
  FontMixing _mixing = FontMixing.theme;
  DecorIntensity _intensity = DecorIntensity.balanced;
  bool _useEmoji = true;
  bool _useMarks = true;
  bool _useLookalikes = true;
  bool _useFfInvisibleSpace = true;
  String? _emojiGroupId;

  List<GeneratedDesign> _results = const [];
  List<String> _notes = const [];
  String _generatedFor = '';
  int _round = 0;

  LibraryStorageService? _storage;
  Set<String> _favoriteTexts = {};

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialName);
    final batch = DesignEngine.generate(_request(count: _count));
    _results = batch.designs;
    _notes = batch.notes;
    _generatedFor = DesignEngine.cleanName(_controller.text);
    _loadStorage();
  }

  @override
  void dispose() {
    _controller.dispose();
    _customEmojiController.dispose();
    _floatingTagController.dispose();
    _normalScroll.dispose();
    _proBioScroll.dispose();
    _freeFireScroll.dispose();
    _fontStylesScroll.dispose();
    super.dispose();
  }

  ScrollController get _activeScrollController {
    if (_mode == 1) return _fontStylesScroll;
    return switch (_styleMode) {
      NameStudioMode.normal => _normalScroll,
      NameStudioMode.proBio => _proBioScroll,
      NameStudioMode.freeFire => _freeFireScroll,
    };
  }

  /// Scans the downloaded offline Unicode database for extra A–Z / a–z
  /// lookalikes when Advanced Unicode Mode is enabled. Non-fatal when the DB
  /// has not been downloaded yet (the large built-in catalog is always active).
  Future<void> _ensureAdvancedScan() async {
    try {
      final db = await ref.read(unicodeDatabaseProvider.future);
      final added = await AdvancedUnicodeScanner.scanAndMerge(db);
      if (added > 0 && mounted) {
        _generate();
      }
    } catch (_) {
      // Built-in Advanced Lookalikes catalog works completely offline.
    }
  }

  // ---- generation -------------------------------------------------------

  List<String> _customEmojis() {
    final typed = [
      for (final grapheme in splitGraphemes(_customEmojiController.text))
        if (!isBlankGrapheme(grapheme)) grapheme,
    ];
    if (typed.isNotEmpty) {
      return typed;
    }
    final groupId = _emojiGroupId;
    final group = groupId == null ? null : EmojiCatalog.byId(groupId);
    return group?.emojis ?? const [];
  }

  DesignRequest _request({required int count, Set<String> exclude = const {}}) {
    final themeId = _themeId;
    final seed = widget.seed;
    return DesignRequest(
      name: _controller.text,
      themeIds: themeId == null ? const [] : [themeId],
      count: count,
      fontIds: _fontIds.toList(),
      fontMixing: _mixing,
      useEmoji: _useEmoji,
      customEmojis: _useEmoji ? _customEmojis() : const [],
      useMarks: _useMarks,
      advancedUnicode: _normalAdvancedUnicode,
      megaDecorative: _normalMegaDecorative,
      intensity: _intensity,
      seed: seed == null ? null : seed + _round,
      exclude: exclude,
    );
  }

  void _generate({bool more = false, bool applySmartIntent = true}) {
    FocusScope.of(context).unfocus();
    _round++;
    String targetName = _controller.text;
    if (!more && applySmartIntent) {
      final intent = SmartQueryParser.parse(_controller.text);
      if (intent.symbolSearchQuery != null) {
        final q = Uri.encodeQueryComponent(intent.symbolSearchQuery!);
        context.push('/mega-browser?q=$q');
        return;
      }
      if (intent.name.isNotEmpty) {
        targetName = intent.name;
      }
      if (intent.mode != null) {
        _styleMode = intent.mode!;
        _mode = 0;
      }
      if (intent.freeFireStyle != null) {
        _ffStyle = intent.freeFireStyle!;
      }
      if (intent.enableAdvancedUnicode) {
        _normalAdvancedUnicode = true;
        _proAdvancedUnicode = true;
        _ffAdvancedUnicode = true;
        _ensureAdvancedScan();
      }
      if (intent.enableMegaDecorative) {
        _normalMegaDecorative = true;
        _proMegaDecorative = true;
        _ffMegaDecorative = true;
      }
    }
    final existing = more ? _results.map((d) => d.text).toSet() : <String>{};
    final seed = widget.seed;
    final DesignBatch batch;
    switch (_styleMode) {
      case NameStudioMode.normal:
        batch = DesignEngine.generate(
          DesignRequest(
            name: targetName,
            themeIds: _themeId == null ? const [] : [_themeId!],
            count: _count,
            fontIds: _fontIds.toList(),
            fontMixing: _mixing,
            useEmoji: _useEmoji,
            customEmojis: _useEmoji ? _customEmojis() : const [],
            useMarks: _useMarks,
            advancedUnicode: _normalAdvancedUnicode,
            megaDecorative: _normalMegaDecorative,
            intensity: _intensity,
            seed: seed == null ? null : seed + _round,
            exclude: existing,
          ),
        );
      case NameStudioMode.proBio:
        batch = ProNameEngine.generateProBio(
          targetName,
          count: _count,
          seed: seed == null ? null : seed + _round,
          useLookalikes: _useLookalikes,
          useMarks: _useMarks,
          advancedUnicode: _proAdvancedUnicode,
          megaDecorative: _proMegaDecorative,
          floatingTag: _floatingTagController.text,
          onlyPreset: _proPreset,
          onlyFamily: _proFamily,
          exclude: existing,
        );
      case NameStudioMode.freeFire:
        batch = ProNameEngine.generateFreeFire(
          targetName,
          count: _count,
          seed: seed == null ? null : seed + _round,
          useInvisibleSpace: _useFfInvisibleSpace,
          strictLimit: _ffStrictLimit,
          advancedUnicode: _ffAdvancedUnicode,
          megaDecorative: _ffMegaDecorative,
          style: _ffStyle,
          letterStyle: _ffLetterStyle,
          exclude: existing,
        );
    }
    setState(() {
      _results = more ? [..._results, ...batch.designs] : batch.designs;
      _notes = batch.notes;
      _generatedFor = DesignEngine.cleanName(targetName);
    });
  }

  void _setStyleMode(NameStudioMode next) {
    if (_styleMode == next) return;
    _styleMode = next;
    _generate(applySmartIntent: false);
  }

  // ---- storage, copy, share ---------------------------------------------

  Future<void> _loadStorage() async {
    final storage = await _store();
    if (storage == null || !mounted) {
      return;
    }
    setState(() {
      _favoriteTexts = {
        for (final entry in storage.getFavorites())
          if (entry.kind == _designKind || entry.kind == _styleKind)
            entry.content,
      };
    });
  }

  Future<LibraryStorageService?> _store() async {
    final existing = _storage;
    if (existing != null) {
      return existing;
    }
    try {
      final preferences = await SharedPreferences.getInstance();
      return _storage = LibraryStorageService(preferences);
    } catch (_) {
      // Storage is a convenience: copying must keep working without it.
      return null;
    }
  }

  void _toast(String message) {
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          duration: const Duration(milliseconds: 1600),
        ),
      );
  }

  Future<void> _copy(String text, String kind) async {
    await Clipboard.setData(ClipboardData(text: text));
    final storage = await _store();
    await storage?.addHistory(
      kind: kind,
      title: _generatedFor.isEmpty ? 'Name design' : _generatedFor,
      content: text,
    );
    if (!mounted) {
      return;
    }
    _toast('Copied');
  }

  Future<void> _toggleFavorite(String text, String kind) async {
    final storage = await _store();
    if (storage == null) {
      return;
    }
    final saved = await storage.toggleFavorite(
      kind: kind,
      title: _generatedFor.isEmpty ? 'Name design' : _generatedFor,
      content: text,
    );
    if (!mounted) {
      return;
    }
    setState(() {
      if (saved) {
        _favoriteTexts = {..._favoriteTexts, text};
      } else {
        _favoriteTexts = {..._favoriteTexts}..remove(text);
      }
    });
    _toast(saved ? 'Saved to Library' : 'Removed from Library');
  }

  Future<void> _showDetails(GeneratedDesign design) async {
    final action = await showDesignDetails(context, design);
    if (!mounted || action == null) {
      return;
    }
    switch (action) {
      case DesignAction.copy:
        await _copy(design.text, _designKind);
      case DesignAction.copyCodePoints:
        await Clipboard.setData(
          ClipboardData(text: ExportFormats.codePointsOf(design.text)),
        );
        if (mounted) {
          _toast('Code points copied');
        }
      case DesignAction.share:
        await _guarded(() => ShareService.shareText(design.text));
      case DesignAction.addToCollection:
        await showAddToCollectionSheet(context, value: design.text);
    }
  }

  Future<void> _guarded(Future<void> Function() action) async {
    try {
      await action();
    } catch (error) {
      if (mounted) {
        _toast('Could not complete that: $error');
      }
    }
  }

  List<String> get _resultTexts => [for (final d in _results) d.text];

  Future<void> _bulk(String action) async {
    if (_results.isEmpty) {
      return;
    }
    final texts = _resultTexts;
    switch (action) {
      case 'copy':
        await Clipboard.setData(
          ClipboardData(text: ExportFormats.toText(texts)),
        );
        if (mounted) {
          _toast('Copied ${texts.length} designs');
        }
      case 'codepoints':
        await Clipboard.setData(
          ClipboardData(text: ExportFormats.toCodePointReport(texts)),
        );
        if (mounted) {
          _toast('Copied designs with code points');
        }
      case 'txt':
        await _guarded(
          () => ShareService.shareFile(
            content: ExportFormats.toText(texts),
            fileName: 'unicode-designs.txt',
            mimeType: 'text/plain',
          ),
        );
      case 'json':
        await _guarded(
          () => ShareService.shareFile(
            content: ExportFormats.toJson(
              [
                for (final d in _results)
                  ExportItem(
                    text: d.text,
                    theme: d.themeId,
                    fonts: d.fontIds,
                  ),
              ],
              name: _generatedFor,
              generatedAt: DateTime.now(),
            ),
            fileName: 'unicode-designs.json',
            mimeType: 'application/json',
          ),
        );
      case 'share':
        await _guarded(
          () => ShareService.shareText(ExportFormats.toText(texts)),
        );
    }
  }

  // ---- build ------------------------------------------------------------

  TextStyle? _sectionStyle(BuildContext context) =>
      Theme.of(context).textTheme.labelLarge?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            letterSpacing: 1.2,
            fontWeight: FontWeight.w700,
          );

  @override
  Widget build(BuildContext context) {
    final List<FontStyledText> fontStyles =
        _mode == 1 ? DesignEngine.fontStyles(_controller.text) : const [];
    final itemCount = _mode == 0 ? _results.length : fontStyles.length;
    final nameChanged = _mode == 0 &&
        _results.isNotEmpty &&
        DesignEngine.cleanName(_controller.text) != _generatedFor;

    return Scaffold(
      appBar: const GlassAppBar(title: Text('Name Studio')),
      body: FastScrollOverlay(
        controller: _activeScrollController,
        topInset: 10,
        bottomInset: 76,
        alwaysShowRail: true,
        topButtonKey: const Key('studio-scroll-top'),
        bottomButtonKey: const Key('studio-scroll-bottom'),
        sliderKey: const Key('studio-scroll-slider'),
        floatingDownKey: const Key('studio-scroll-down-fab'),
        child: CustomScrollView(
            key: PageStorageKey('name-studio-$_mode-${_styleMode.name}'),
            controller: _activeScrollController,
            primary: false,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.manual,
            physics: const ClampingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 16, 34, 0),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    _nameField(),
                    const SizedBox(height: 14),
                    SegmentedButton<int>(
                      segments: const [
                        ButtonSegment(
                          value: 0,
                          label: Text('Designs'),
                          icon: Icon(Icons.auto_awesome_rounded),
                        ),
                        ButtonSegment(
                          value: 1,
                          label: Text('Font styles'),
                          icon: Icon(Icons.text_fields_rounded),
                        ),
                      ],
                      selected: {_mode},
                      onSelectionChanged: (selection) =>
                          setState(() => _mode = selection.first),
                    ),
                    const SizedBox(height: 16),
                    if (_mode == 0) ..._designControls(context, nameChanged),
                    if (_mode == 1) ..._fontModeIntro(context),
                    if (_mode == 0 && _notes.isNotEmpty)
                      for (final note in _notes)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Text(
                            note,
                            style: const TextStyle(color: Colors.amber),
                          ),
                        ),
                    if (_mode == 0 && _results.isNotEmpty)
                      _resultsHeader(context),
                  ]),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 34, 0),
                sliver: SliverList.separated(
                  itemCount: itemCount,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    if (_mode == 1) {
                      final style = fontStyles[index];
                      return DesignCard(
                        text: style.text,
                        caption: style.font.label,
                        isFavorite: _favoriteTexts.contains(style.text),
                        onCopy: () => _copy(style.text, _styleKind),
                        onFavorite: () =>
                            _toggleFavorite(style.text, _styleKind),
                        onAddToCollection: () =>
                            showAddToCollectionSheet(context, value: style.text),
                      );
                    }
                    final design = _results[index];
                    final isSignatureCard =
                        _styleMode == NameStudioMode.proBio &&
                            design.warnings.any(
                              (w) => w.message.contains('Signature preset'),
                            );
                    return DesignCard(
                      text: design.text,
                      caption: designCaption(design),
                      hasCaution: design.hasCautions,
                      useNativeText: _nativeCardPreview,
                      isFeatured: isSignatureCard,
                      isFavorite: _favoriteTexts.contains(design.text),
                      onCopy: () => _copy(design.text, _designKind),
                      onFavorite: () =>
                          _toggleFavorite(design.text, _designKind),
                      onAddToCollection: () =>
                          showAddToCollectionSheet(context, value: design.text),
                      onDetails: () => _showDetails(design),
                    );
                  },
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 16, 34, 108),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    if (_mode == 0 && _results.isNotEmpty)
                      Center(
                        child: GlassButton(
                          label: 'Generate more',
                          icon: Icons.add_rounded,
                          onPressed: () => _generate(more: true),
                        ),
                      ),
                    const SizedBox(height: 16),
                    Text(
                      renderingDisclaimer,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                  ]),
                ),
              ),
            ],
          ),
      ),
    );
  }

  Widget _nameField() {
    final intent = SmartQueryParser.parse(_controller.text);
    final singleVariations = intent.isSingleLetter
        ? Lookalikes.allVariationsFor(
            intent.name,
            bmpOnly: false,
            advanced: true,
          )
        : const <String>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _controller,
          maxLength: 80,
          textInputAction: TextInputAction.search,
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) {
            if (_mode == 0) {
              _generate();
            }
          },
          decoration: InputDecoration(
            labelText: 'Your name or request',
            hintText: 'e.g. Ronak, "Ronak special bio", "A", or "arrow"',
            counterText: '',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: _controller.text.isEmpty
                ? IconButton(
                    tooltip: 'Browse 3,890+ symbols',
                    icon: const Icon(Icons.manage_search_rounded),
                    onPressed: () => context.push('/mega-browser'),
                  )
                : IconButton(
                    tooltip: 'Clear name',
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () {
                      _controller.clear();
                      setState(() {});
                    },
                  ),
          ),
        ),
        if (intent.summary.isNotEmpty) ...[
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              ActionChip(
                key: const Key('smart-intent-chip'),
                avatar: Icon(
                  intent.symbolSearchQuery != null
                      ? Icons.manage_search_rounded
                      : Icons.auto_awesome_rounded,
                  size: 16,
                ),
                label: Text(intent.summary),
                onPressed: () {
                  if (intent.symbolSearchQuery != null) {
                    final q =
                        Uri.encodeQueryComponent(intent.symbolSearchQuery!);
                    context.push('/mega-browser?q=$q');
                  } else {
                    _generate();
                  }
                },
              ),
              ActionChip(
                avatar: const Icon(Icons.manage_search_rounded, size: 16),
                label: const Text('Mega Browser'),
                onPressed: () => context.push('/mega-browser'),
              ),
            ],
          ),
        ],
        if (singleVariations.isNotEmpty) ...[
          const SizedBox(height: 8),
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              primary: false,
              itemCount: singleVariations.length,
              separatorBuilder: (_, __) => const SizedBox(width: 6),
              itemBuilder: (context, index) {
                final glyph = singleVariations[index];
                return ActionChip(
                  label: Text(
                    glyph,
                    style: unicodeTextStyle(
                      fontSize: 18,
                      color: Theme.of(context).colorScheme.onSurface,
                      fallback: fallbackForCluster(glyph),
                    ),
                  ),
                  onPressed: () => _copy(glyph, _styleKind),
                );
              },
            ),
          ),
        ],
      ],
    );
  }

  List<Widget> _fontModeIntro(BuildContext context) => [
        Text(
          'Every Unicode font style for your name. Characters a style cannot '
          'represent (for example Hindi letters) stay exactly as typed.',
          style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => showLetterDesignerSheet(
              context,
              initialName: _controller.text,
              advancedUnicode: _normalAdvancedUnicode,
              onRequestScan: _ensureAdvancedScan,
            ),
            icon: const Icon(Icons.tune_rounded, size: 18),
            label: const Text('Customize letter-by-letter'),
          ),
        ),
        const SizedBox(height: 14),
      ];

  String _optionsSummary(DesignTheme? theme, int ffSlots) {
    switch (_styleMode) {
      case NameStudioMode.normal:
        return '${theme?.label ?? 'All themes'} · $_count designs';
      case NameStudioMode.proBio:
        final presetLabel = _proPreset?.label ?? 'All presets';
        return '$presetLabel · $_count designs';
      case NameStudioMode.freeFire:
        final limit = _ffStrictLimit ? '$ffSlots/$freeFireMaxSlots' : 'Long';
        return '${_ffStyle.label} · ${_ffLetterStyle.label} · $limit';
    }
  }

  Widget _signatureQuickStrip(BuildContext context) {
    final previews = BlueprintPools.signaturePreviews(_controller.text);
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: 'SIGNATURE PRESETS',
          accentColor: AppAccents.violet,
          trailing: Text(
            'Tap to apply',
            style: TextStyle(
              fontSize: 11,
              color: scheme.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 76,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            primary: false,
            itemCount: previews.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final item = previews[index];
              final selected = _styleMode == NameStudioMode.proBio &&
                  _proPreset == item.preset;
              return SizedBox(
                width: 224,
                child: Material(
                  color: selected
                      ? scheme.primary.withValues(alpha: isDark ? 0.24 : 0.12)
                      : (isDark
                          ? const Color(0xC2141626)
                          : const Color(0xF5FFFFFF)),
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    key: Key('sig-preset-${item.preset.name}'),
                    borderRadius: BorderRadius.circular(14),
                    onTap: () {
                      setState(() {
                        _styleMode = NameStudioMode.proBio;
                        _proPreset = item.preset;
                        _mode = 0;
                      });
                      _generate(applySmartIntent: false);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: selected
                              ? scheme.primary
                              : (isDark
                                  ? const Color(0x2BFFFFFF)
                                  : const Color(0xB8CBD5E1)),
                          width: selected ? 1.4 : 0.9,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  item.preset.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: selected
                                        ? (isDark
                                            ? Colors.white
                                            : scheme.primary)
                                        : scheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                              if (selected)
                                Icon(
                                  Icons.check_circle_rounded,
                                  size: 14,
                                  color: scheme.primary,
                                ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          UnicodeRichText(
                            text: item.preview,
                            fontSize: 14,
                            height: 1.25,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            color: scheme.onSurface,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _studioAccordionCard({
    required BuildContext context,
    required Key cardKey,
    required Key toggleKey,
    required bool expanded,
    required VoidCallback onToggle,
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    List<Widget> badges = const [],
    required Widget child,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;
    return Container(
      key: cardKey,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xC2141626) : const Color(0xEBFFFFFF),
        borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
        border: Border.all(
          color: expanded
              ? scheme.primary.withValues(alpha: isDark ? 0.5 : 0.38)
              : (isDark
                  ? const Color(0x2BFFFFFF)
                  : const Color(0xB8CBD5E1)),
          width: expanded ? 1.1 : 0.9,
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            InkWell(
              key: toggleKey,
              borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
              onTap: onToggle,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    IconBadge(
                      icon: icon,
                      color: iconColor,
                      size: 34,
                      iconSize: 17,
                      radius: 10,
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleSmall
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                              ),
                              if (badges.isNotEmpty) ...[
                                const SizedBox(width: 6),
                                ...badges,
                              ],
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 4),
                    AnimatedRotation(
                      turns: expanded ? 0.5 : 0.0,
                      duration: AppMotion.standard,
                      curve: AppMotion.easeOut,
                      child: Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: expanded
                            ? scheme.primary
                            : scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            AnimatedSize(
              duration: AppMotion.standard,
              curve: AppMotion.easeOut,
              alignment: Alignment.topCenter,
              child: expanded
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Divider(height: 1),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                          child: child,
                        ),
                      ],
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _designControls(BuildContext context, bool nameChanged) {
    final theme = _themeId == null ? null : DesignThemes.byId(_themeId!);
    final ffSlots = freeFireSlotCount(_controller.text.trim());
    final advActive = switch (_styleMode) {
      NameStudioMode.normal => _normalAdvancedUnicode,
      NameStudioMode.proBio => _proAdvancedUnicode,
      NameStudioMode.freeFire => _ffAdvancedUnicode,
    };
    final megaActive = switch (_styleMode) {
      NameStudioMode.normal => _normalMegaDecorative,
      NameStudioMode.proBio => _proMegaDecorative,
      NameStudioMode.freeFire => _ffMegaDecorative,
    };

    return [
      _signatureQuickStrip(context),
      const SizedBox(height: 12),
      SegmentedButton<NameStudioMode>(
        segments: const [
          ButtonSegment(
            value: NameStudioMode.normal,
            label: Text('Normal'),
          ),
          ButtonSegment(
            value: NameStudioMode.proBio,
            label: Text('Pro Bio'),
          ),
          ButtonSegment(
            value: NameStudioMode.freeFire,
            label: Text('Free Fire'),
          ),
        ],
        selected: {_styleMode},
        onSelectionChanged: (selection) => _setStyleMode(selection.first),
      ),
      const SizedBox(height: 10),
      // Primary generate button stays right above the fold in compact mode.
      Row(
        children: [
          Expanded(
            child: GlassButton(
              label: 'Generate $_count designs',
              icon: Icons.auto_awesome_rounded,
              filled: true,
              onPressed: _generate,
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            height: 44,
            child: OutlinedButton(
              onPressed: () => setState(() => _optionsExpanded = !_optionsExpanded),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.tune_rounded, size: 17),
                  const SizedBox(width: 4),
                  AnimatedRotation(
                    turns: _optionsExpanded ? 0.5 : 0.0,
                    duration: AppMotion.standard,
                    curve: AppMotion.easeOut,
                    child: const Icon(Icons.keyboard_arrow_down_rounded, size: 18),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      if (nameChanged)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            'The name changed. Tap Generate to update the designs.',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontSize: 11.5,
            ),
          ),
        ),
      const SizedBox(height: 10),
      _studioAccordionCard(
        context: context,
        cardKey: const Key('studio-options-card'),
        toggleKey: const Key('studio-options-toggle'),
        expanded: _optionsExpanded,
        onToggle: () => setState(() => _optionsExpanded = !_optionsExpanded),
        icon: Icons.tune_rounded,
        iconColor: AppAccents.cyan,
        title: 'Options & Presets',
        subtitle: _optionsSummary(theme, ffSlots),
        badges: [
          if (advActive)
            const StatusPill(label: 'ADV', color: AppAccents.violet),
          if (megaActive) ...[
            const SizedBox(width: 4),
            const StatusPill(label: 'MEGA', color: AppAccents.cyan),
          ],
          if (_nativeCardPreview) ...[
            const SizedBox(width: 4),
            const StatusPill(label: 'NAT', color: AppAccents.emerald),
          ],
        ],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_styleMode == NameStudioMode.proBio) ...[
              Text(
                '7-layer blueprint engine + your 3 handcrafted signature '
                'presets (Ribbon Butterfly, Signature Arrow, Winged Halo).',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  ChoiceChip(
                    label: const Text('All styles'),
                    selected: _proPreset == null,
                    onSelected: (_) {
                      setState(() => _proPreset = null);
                      _generate();
                    },
                  ),
                  for (final preset in BlueprintPreset.values)
                    ChoiceChip(
                      avatar: preset.isSignature
                          ? const Icon(Icons.star_rounded, size: 14)
                          : null,
                      label: Text(preset.label),
                      selected: _proPreset == preset,
                      onSelected: (_) {
                        setState(() => _proPreset = preset);
                        _generate();
                      },
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  ChoiceChip(
                    label: const Text('Auto family'),
                    selected: _proFamily == null,
                    onSelected: (_) {
                      setState(() => _proFamily = null);
                      _generate();
                    },
                  ),
                  for (final fam in const [
                    LookalikeFamily.boldMathGreek,
                    LookalikeFamily.boldItalic,
                    LookalikeFamily.boldSerif,
                    LookalikeFamily.softMixedCase,
                    LookalikeFamily.smallCapsSuper,
                    LookalikeFamily.gothicHybrid,
                  ])
                    ChoiceChip(
                      label: Text(fam.label),
                      selected: _proFamily == fam,
                      onSelected: (_) {
                        setState(() => _proFamily = fam);
                        _generate();
                      },
                    ),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  key: const Key('open-letter-studio'),
                  onPressed: () => showLetterDesignerSheet(
                    context,
                    initialName: _controller.text,
                    advancedUnicode: _proAdvancedUnicode,
                    onRequestScan: _ensureAdvancedScan,
                  ),
                  icon: const Icon(Icons.tune_rounded, size: 18),
                  label: const Text('Customize letter-by-letter'),
                ),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                key: const Key('pro-advanced-unicode-switch'),
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: const Text('Advanced Unicode Mode'),
                subtitle: const Text(
                  'Mixes all A–Z / a–z Unicode lookalike variations',
                ),
                value: _proAdvancedUnicode,
                onChanged: (v) {
                  setState(() => _proAdvancedUnicode = v);
                  if (v) _ensureAdvancedScan();
                  _generate(applySmartIntent: false);
                },
              ),
              SwitchListTile(
                key: const Key('pro-mega-decorative-switch'),
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: const Text('Mega Decorative Mode'),
                subtitle: const Text(
                  'Unlocks expanded anchors, rails, arrows & rare frames',
                ),
                value: _proMegaDecorative,
                onChanged: (v) {
                  setState(() => _proMegaDecorative = v);
                  _generate(applySmartIntent: false);
                },
              ),
              const SizedBox(height: 8),
              TextField(
                key: const Key('pro-floating-tag-field'),
                controller: _floatingTagController,
                maxLength: 16,
                decoration: const InputDecoration(
                  labelText: 'Floating tag above line (optional)',
                  hintText: 'e.g. cute, king, meri maa',
                  counterText: '',
                  isDense: true,
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: const Text('Multi-variant lookalikes'),
                subtitle: const Text('Each letter picks its own Unicode twin'),
                value: _useLookalikes,
                onChanged: (v) => setState(() => _useLookalikes = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: const Text('Uneven underlines & rare marks'),
                value: _useMarks,
                onChanged: (v) => setState(() => _useMarks = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: const Text('Native preview in cards (slower scroll)'),
                subtitle: const Text('Tap any card → Details for box-free view'),
                value: _nativeCardPreview,
                onChanged: (v) => setState(() => _nativeCardPreview = v),
              ),
            ] else if (_styleMode == NameStudioMode.freeFire) ...[
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                children: [
                  StatusPill(
                    label: _ffStrictLimit
                        ? 'Free Fire limit: $ffSlots / $freeFireMaxSlots slots'
                        : 'Extended FF / Clan Bio ($ffSlots slots typed)',
                    color: (!_ffStrictLimit || ffSlots <= freeFireMaxSlots)
                        ? AppAccents.emerald
                        : Theme.of(context).colorScheme.error,
                    icon: (!_ffStrictLimit || ffSlots <= freeFireMaxSlots)
                        ? Icons.check_circle_rounded
                        : Icons.warning_amber_rounded,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  ActionChip(
                    avatar: const Icon(Icons.space_bar_rounded, size: 16),
                    label: const Text('Copy U+3164 (ㅤ)'),
                    onPressed: () async {
                      await Clipboard.setData(
                        const ClipboardData(text: freeFireInvisibleSpace),
                      );
                      if (mounted) {
                        _toast('Invisible space U+3164 copied');
                      }
                    },
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.space_bar_rounded, size: 16),
                    label: const Text('Copy U+2800 (⠀)'),
                    onPressed: () async {
                      await Clipboard.setData(
                        const ClipboardData(text: freeFireBrailleSpace),
                      );
                      if (mounted) {
                        _toast('Braille blank space U+2800 copied');
                      }
                    },
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Pro Free Fire combos: ꧁༒…༒꧂, ঔৣ☬…☬ঔৣ, 『ᴾᴿᴼ』…࿐, '
                '亗ㅤ…ツㅤ亗, Ꭲsㅤ乂ㅤ…→➈, Cherokee & Exotic letter styles.',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  for (final item in FreeFireStyle.values)
                    ChoiceChip(
                      label: Text(item.label),
                      selected: _ffStyle == item,
                      onSelected: (_) {
                        setState(() => _ffStyle = item);
                        _generate();
                      },
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  for (final ls in FreeFireLetterStyle.values)
                    if (!_ffStrictLimit || ls != FreeFireLetterStyle.mono)
                      ChoiceChip(
                        label: Text(ls.label),
                        selected: _ffLetterStyle == ls,
                        onSelected: (_) {
                          setState(() => _ffLetterStyle = ls);
                          _generate();
                        },
                      ),
                ],
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: const Text('Use invisible space (U+3164)'),
                value: _useFfInvisibleSpace,
                onChanged: (v) {
                  setState(() => _useFfInvisibleSpace = v);
                  _generate();
                },
              ),
              SwitchListTile(
                key: const Key('ff-advanced-unicode-switch'),
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: const Text('Advanced Unicode Mode'),
                subtitle: const Text(
                  'Uses all available A–Z / a–z lookalike variations',
                ),
                value: _ffAdvancedUnicode,
                onChanged: (v) {
                  setState(() => _ffAdvancedUnicode = v);
                  if (v) _ensureAdvancedScan();
                  _generate(applySmartIntent: false);
                },
              ),
              SwitchListTile(
                key: const Key('ff-mega-decorative-switch'),
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: const Text('Mega Decorative Mode'),
                subtitle: const Text(
                  'Adds expanded frames, arrows & decorative wraps',
                ),
                value: _ffMegaDecorative,
                onChanged: (v) {
                  setState(() => _ffMegaDecorative = v);
                  _generate(applySmartIntent: false);
                },
              ),
              SwitchListTile(
                key: const Key('ff-strict-limit-switch'),
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: const Text('Allow long / bio FF styles (>12 slots)'),
                subtitle: const Text(
                  'Unlocks ꧁𖤍𖤓…𖤓𖤍꧂, 𝙰𝙻𝙾𝙽𝙴, 🅥, †̶ᵉ̶ᶜ̶ʰ & full clan tags',
                ),
                value: !_ffStrictLimit,
                onChanged: (allowLong) {
                  setState(() {
                    _ffStrictLimit = !allowLong;
                    if (_ffStrictLimit &&
                        _ffLetterStyle == FreeFireLetterStyle.mono) {
                      _ffLetterStyle = FreeFireLetterStyle.auto;
                    }
                  });
                  _generate();
                },
              ),
              SwitchListTile(
                key: const Key('ff-native-preview-switch'),
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: const Text('Native preview in cards (slower scroll)'),
                subtitle: const Text('Tap any card → Details for box-free view'),
                value: _nativeCardPreview,
                onChanged: (v) => setState(() => _nativeCardPreview = v),
              ),
              const SizedBox(height: 6),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  key: const Key('open-ff-letter-studio'),
                  onPressed: () => showLetterDesignerSheet(
                    context,
                    initialName: _controller.text,
                    freeFireMode: true,
                    advancedUnicode: _ffAdvancedUnicode,
                    strictLimit: _ffStrictLimit,
                    onRequestScan: _ensureAdvancedScan,
                  ),
                  icon: const Icon(Icons.tune_rounded, size: 18),
                  label: const Text('Customize letter-by-letter'),
                ),
              ),
            ] else ...[
              Text('THEME', style: _sectionStyle(context)),
              const SizedBox(height: 8),
              SizedBox(
                height: 40,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  primary: false,
                  itemCount: DesignThemes.all.length + 1,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return ChoiceChip(
                        label: const Text('All themes'),
                        selected: _themeId == null,
                        onSelected: (_) => setState(() => _themeId = null),
                      );
                    }
                    final item = DesignThemes.all[index - 1];
                    return ChoiceChip(
                      label: Text(item.label),
                      selected: _themeId == item.id,
                      onSelected: (_) => setState(() => _themeId = item.id),
                    );
                  },
                ),
              ),
              const SizedBox(height: 6),
              Text(
                theme?.blurb ?? 'A mix of every theme',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 6),
              SwitchListTile(
                key: const Key('normal-advanced-unicode-switch'),
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: const Text('Advanced Unicode Mode'),
                subtitle: const Text(
                  'Scans & mixes all A–Z / a–z Unicode lookalike variations',
                ),
                value: _normalAdvancedUnicode,
                onChanged: (v) {
                  setState(() => _normalAdvancedUnicode = v);
                  if (v) _ensureAdvancedScan();
                  _generate(applySmartIntent: false);
                },
              ),
              SwitchListTile(
                key: const Key('normal-mega-decorative-switch'),
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: const Text('Mega Decorative Mode'),
                subtitle: const Text(
                  'Adds expanded frames, brackets, anchors & arrows',
                ),
                value: _normalMegaDecorative,
                onChanged: (v) {
                  setState(() => _normalMegaDecorative = v);
                  _generate(applySmartIntent: false);
                },
              ),
              SwitchListTile(
                key: const Key('normal-native-preview-switch'),
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: const Text('Native preview in cards (slower scroll)'),
                subtitle: const Text(
                  'Fixes hidden math + underline names inside cards',
                ),
                value: _nativeCardPreview,
                onChanged: (v) => setState(() => _nativeCardPreview = v),
              ),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  key: const Key('open-normal-letter-studio'),
                  onPressed: () => showLetterDesignerSheet(
                    context,
                    initialName: _controller.text,
                    advancedUnicode: _normalAdvancedUnicode,
                    onRequestScan: _ensureAdvancedScan,
                  ),
                  icon: const Icon(Icons.tune_rounded, size: 18),
                  label: const Text('Customize letter-by-letter'),
                ),
              ),
            ],
            const SizedBox(height: 12),
            Text('NUMBER OF DESIGNS', style: _sectionStyle(context)),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<int>(
                segments: const [
                  ButtonSegment(value: 20, label: Text('20')),
                  ButtonSegment(value: 50, label: Text('50')),
                  ButtonSegment(value: 100, label: Text('100')),
                ],
                selected: {_count},
                onSelectionChanged: (selection) =>
                    setState(() => _count = selection.first),
              ),
            ),
          ],
        ),
      ),
      if (_styleMode == NameStudioMode.normal) ...[
        const SizedBox(height: 8),
        _studioAccordionCard(
          context: context,
          cardKey: const Key('customize-decoration-card'),
          toggleKey: const Key('customize-decoration-toggle'),
          expanded: _customizeExpanded,
          onToggle: () =>
              setState(() => _customizeExpanded = !_customizeExpanded),
          icon: Icons.auto_fix_high_rounded,
          iconColor: AppAccents.violet,
          title: 'Customize decoration',
          subtitle: 'Fonts, emoji, marks, intensity',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: _customizeChildren(context),
          ),
        ),
      ],
      const SizedBox(height: 14),
    ];
  }

  List<Widget> _customizeChildren(BuildContext context) {
    final fonts = [
      for (final font in TextFonts.all)
        if (font.id != 'plain') font,
    ];
    return [
      Text('FONT STYLES', style: _sectionStyle(context)),
      const SizedBox(height: 4),
      Text(
        'None selected means each theme uses its own fonts.',
        style: TextStyle(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          fontSize: 12,
        ),
      ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          for (final font in fonts)
            FilterChip(
              label: Text(font.label),
              selected: _fontIds.contains(font.id),
              onSelected: (selected) => setState(() {
                if (selected) {
                  _fontIds.add(font.id);
                } else {
                  _fontIds.remove(font.id);
                }
              }),
            ),
        ],
      ),
      const SizedBox(height: 14),
      Text('MIX FONTS IN ONE NAME', style: _sectionStyle(context)),
      const SizedBox(height: 8),
      SegmentedButton<FontMixing>(
        segments: const [
          ButtonSegment(value: FontMixing.theme, label: Text('Auto')),
          ButtonSegment(value: FontMixing.never, label: Text('Single')),
          ButtonSegment(value: FontMixing.often, label: Text('Mixed')),
        ],
        selected: {_mixing},
        onSelectionChanged: (selection) =>
            setState(() => _mixing = selection.first),
      ),
      const SizedBox(height: 14),
      Text('INTENSITY', style: _sectionStyle(context)),
      const SizedBox(height: 8),
      SegmentedButton<DecorIntensity>(
        segments: const [
          ButtonSegment(value: DecorIntensity.subtle, label: Text('Subtle')),
          ButtonSegment(
            value: DecorIntensity.balanced,
            label: Text('Balanced'),
          ),
          ButtonSegment(value: DecorIntensity.rich, label: Text('Rich')),
        ],
        selected: {_intensity},
        onSelectionChanged: (selection) =>
            setState(() => _intensity = selection.first),
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Combining marks on letters'),
        subtitle: const Text('Dots, lines and arrows above or below letters'),
        value: _useMarks,
        onChanged: (value) => setState(() => _useMarks = value),
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Emoji'),
        value: _useEmoji,
        onChanged: (value) => setState(() => _useEmoji = value),
      ),
      if (_useEmoji) ...[
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            ChoiceChip(
              label: const Text('Theme emoji'),
              selected: _emojiGroupId == null,
              onSelected: (_) => setState(() => _emojiGroupId = null),
            ),
            for (final group in EmojiCatalog.groups)
              ChoiceChip(
                label: Text(group.label),
                selected: _emojiGroupId == group.id,
                onSelected: (_) => setState(() => _emojiGroupId = group.id),
              ),
          ],
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _customEmojiController,
          maxLength: 16,
          decoration: const InputDecoration(
            labelText: 'Your own emoji (optional)',
            hintText: '🎀🦋',
            counterText: '',
          ),
        ),
      ],
    ];
  }

  Widget _resultsHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '${_results.length} DESIGNS FOR "$_generatedFor"',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _sectionStyle(context),
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'Copy or export all',
            icon: const Icon(Icons.ios_share_rounded),
            onSelected: _bulk,
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'copy', child: Text('Copy all')),
              PopupMenuItem(
                value: 'codepoints',
                child: Text('Copy all with code points'),
              ),
              PopupMenuItem(value: 'txt', child: Text('Export TXT')),
              PopupMenuItem(value: 'json', child: Text('Export JSON')),
              PopupMenuItem(value: 'share', child: Text('Share all')),
            ],
          ),
        ],
      ),
    );
  }
}
