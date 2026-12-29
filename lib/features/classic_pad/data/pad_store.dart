import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../services/library_storage_service.dart';

/// Display and editing options of the Classic Pad.
class PadSettings {
  const PadSettings({
    this.columns = 8,
    this.listMode = false,
    this.clearButton = false,
    this.noKeyboard = false,
    this.byGrapheme = true,
    this.textSize = 24,
    this.maxAge,
    this.skinTone,
    this.useDeviceFont = false,
    this.multiline = false,
    this.nativeEditor = true,
  });

  final int columns;
  final bool listMode;
  final bool clearButton;
  final bool noKeyboard;
  final bool byGrapheme;
  final double textSize;
  final String? maxAge;
  final int? skinTone;

  /// When false (default), Classic Pad renders glyphs with Android's Roboto +
  /// Noto fallback chain to avoid tofu boxes caused by custom theme fonts.
  final bool useDeviceFont;

  /// Single-line horizontal scrolling matches UnicodePad's editor box by
  /// default so long styled names stay on one continuous line.
  final bool multiline;

  /// Uses a native Android EditText (Minikin text shaper) on Android devices
  /// so complex multi-script combining names render identically to UnicodePad.
  final bool nativeEditor;

  PadSettings copyWith({
    int? columns,
    bool? listMode,
    bool? clearButton,
    bool? noKeyboard,
    bool? byGrapheme,
    double? textSize,
    String? Function()? maxAge,
    int? Function()? skinTone,
    bool? useDeviceFont,
    bool? multiline,
    bool? nativeEditor,
  }) =>
      PadSettings(
        columns: columns ?? this.columns,
        listMode: listMode ?? this.listMode,
        clearButton: clearButton ?? this.clearButton,
        noKeyboard: noKeyboard ?? this.noKeyboard,
        byGrapheme: byGrapheme ?? this.byGrapheme,
        textSize: textSize ?? this.textSize,
        maxAge: maxAge == null ? this.maxAge : maxAge(),
        skinTone: skinTone == null ? this.skinTone : skinTone(),
        useDeviceFont: useDeviceFont ?? this.useDeviceFont,
        multiline: multiline ?? this.multiline,
        nativeEditor: nativeEditor ?? this.nativeEditor,
      );

  Map<String, Object?> toJson() => {
        'columns': columns,
        'listMode': listMode,
        'clearButton': clearButton,
        'noKeyboard': noKeyboard,
        'byGrapheme': byGrapheme,
        'textSize': textSize,
        'maxAge': maxAge,
        'skinTone': skinTone,
        'useDeviceFont': useDeviceFont,
        'multiline': multiline,
        'nativeEditor': nativeEditor,
      };

  factory PadSettings.fromJson(Map<String, dynamic> json) => PadSettings(
        columns: (json['columns'] as int? ?? 8).clamp(1, 64),
        listMode: json['listMode'] as bool? ?? false,
        clearButton: json['clearButton'] as bool? ?? false,
        noKeyboard: json['noKeyboard'] as bool? ?? false,
        byGrapheme: json['byGrapheme'] as bool? ?? true,
        textSize: (json['textSize'] as num? ?? 24).toDouble().clamp(12, 64),
        maxAge: json['maxAge'] as String?,
        skinTone: json['skinTone'] as int?,
        useDeviceFont: json['useDeviceFont'] as bool? ?? false,
        multiline: json['multiline'] as bool? ?? false,
        nativeEditor: json['nativeEditor'] as bool? ?? true,
      );
}

/// Recent characters, current text, past sessions and settings, plus the
/// JSON export and import of all of them together with favorites.
class PadStore {
  PadStore(this._preferences);

  static const maxRecents = 120;
  static const maxSessions = 50;

  static const _recentsKey = 'classic_pad_recents_v1';
  static const _currentKey = 'classic_pad_current_v1';
  static const _sessionsKey = 'classic_pad_sessions_v1';
  static const _settingsKey = 'classic_pad_settings_v1';

  final SharedPreferences _preferences;

  List<String> get recents => _preferences.getStringList(_recentsKey) ?? [];

  List<String> get sessions => _preferences.getStringList(_sessionsKey) ?? [];

  String get current => _preferences.getString(_currentKey) ?? '';

  PadSettings get settings {
    final raw = _preferences.getString(_settingsKey);
    if (raw == null) return const PadSettings();
    try {
      return PadSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } on FormatException {
      return const PadSettings();
    } on TypeError {
      return const PadSettings();
    }
  }

  Future<void> saveSettings(PadSettings value) =>
      _preferences.setString(_settingsKey, jsonEncode(value.toJson()));

  Future<void> saveCurrent(String text) =>
      _preferences.setString(_currentKey, text);

  Future<void> addRecent(String value) => _preferences.setStringList(
        _recentsKey,
        _newestFirst([value, ...recents], maxRecents),
      );

  Future<void> clearRecents() => _preferences.remove(_recentsKey);

  Future<void> archive(String text) async {
    if (text.isEmpty) return;
    await _preferences.setStringList(
      _sessionsKey,
      _newestFirst([text, ...sessions], maxSessions),
    );
  }

  Future<void> removeSession(String text) => _preferences.setStringList(
        _sessionsKey,
        sessions..remove(text),
      );

  String exportJson() {
    final library = LibraryStorageService(_preferences);
    return jsonEncode({
      'format': 'unicode_master_library.pad',
      'version': 1,
      'settings': settings.toJson(),
      'recents': recents,
      'sessions': sessions,
      'favorites': [for (final e in library.getFavorites()) e.toJson()],
    });
  }

  /// Restores an export. With [merge] the existing items are kept. Throws
  /// [FormatException] without changing anything when [source] is not valid.
  Future<void> importJson(String source, {bool merge = true}) async {
    final List<String> newRecents;
    final List<String> newSessions;
    final List<LibraryEntry> favorites;
    final PadSettings newSettings;
    try {
      final data = jsonDecode(source) as Map<String, dynamic>;
      if (data['format'] != 'unicode_master_library.pad') {
        throw const FormatException('Not a Classic Pad export');
      }
      newRecents = List<String>.from(data['recents'] as List);
      newSessions = List<String>.from(data['sessions'] as List);
      favorites = [
        for (final item in data['favorites'] as List)
          LibraryEntry.fromJson(item as Map<String, dynamic>),
      ];
      newSettings =
          PadSettings.fromJson(data['settings'] as Map<String, dynamic>);
    } on TypeError {
      throw const FormatException('The export is damaged');
    }
    final library = LibraryStorageService(_preferences);
    if (!merge) {
      for (final entry in library.getFavorites()) {
        await library.removeFavorite(entry.id);
      }
    }
    for (final entry in favorites.reversed) {
      await library.addFavorite(
        kind: entry.kind,
        title: entry.title,
        content: entry.content,
      );
    }
    await _preferences.setStringList(
      _recentsKey,
      _newestFirst([if (merge) ...recents, ...newRecents], maxRecents),
    );
    await _preferences.setStringList(
      _sessionsKey,
      _newestFirst([if (merge) ...sessions, ...newSessions], maxSessions),
    );
    await saveSettings(newSettings);
  }

  static List<String> _newestFirst(List<String> values, int limit) =>
      values.toSet().take(limit).toList();
}
