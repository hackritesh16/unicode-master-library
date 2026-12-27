import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// A user-created group of favorite Unicode characters, emojis, or styled
/// strings stored offline on the device.
class SymbolCollection {
  const SymbolCollection({
    required this.id,
    required this.name,
    required this.items,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final List<String> items;
  final DateTime createdAt;
  final DateTime updatedAt;

  SymbolCollection copyWith({
    String? name,
    List<String>? items,
    DateTime? updatedAt,
  }) =>
      SymbolCollection(
        id: id,
        name: name ?? this.name,
        items: items ?? this.items,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'name': name,
        'items': items,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory SymbolCollection.fromJson(Map<String, dynamic> json) =>
      SymbolCollection(
        id: json['id'] as String,
        name: json['name'] as String,
        items: (json['items'] as List<dynamic>)
            .map((e) => e as String)
            .toList(),
        createdAt: DateTime.parse(json['createdAt'] as String),
        updatedAt: DateTime.parse(json['updatedAt'] as String),
      );
}

/// Offline persistence for [SymbolCollection]s backed by [SharedPreferences].
///
/// Exact code-point sequences are preserved without normalization.
class SymbolCollectionsService {
  SymbolCollectionsService(this._preferences);

  static const _storageKey = 'custom_symbol_collections_v1';
  static const _exportFormat = 'unicode_master_library.collections';
  static const _exportVersion = 1;

  final SharedPreferences _preferences;

  List<SymbolCollection> getCollections() {
    final raw = _preferences.getString(_storageKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((item) =>
              SymbolCollection.fromJson(item as Map<String, dynamic>))
          .toList();
    } on FormatException {
      return [];
    } on TypeError {
      return [];
    }
  }

  Future<SymbolCollection> createCollection(
    String name, {
    List<String> initialItems = const [],
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError.value(name, 'name', 'Collection name cannot be empty');
    }
    final collections = getCollections();
    final now = DateTime.now();
    var id = '${now.microsecondsSinceEpoch}';
    while (collections.any((c) => c.id == id)) {
      id = '${id}1';
    }
    final uniqueItems = <String>[];
    for (final item in initialItems) {
      if (item.isNotEmpty && !uniqueItems.contains(item)) {
        uniqueItems.add(item);
      }
    }
    final created = SymbolCollection(
      id: id,
      name: trimmed,
      items: uniqueItems,
      createdAt: now,
      updatedAt: now,
    );
    collections.insert(0, created);
    await _write(collections);
    return created;
  }

  Future<bool> renameCollection(String id, String newName) async {
    final trimmed = newName.trim();
    if (trimmed.isEmpty) return false;
    final collections = getCollections();
    final index = collections.indexWhere((c) => c.id == id);
    if (index < 0) return false;
    collections[index] = collections[index].copyWith(
      name: trimmed,
      updatedAt: DateTime.now(),
    );
    await _write(collections);
    return true;
  }

  Future<bool> deleteCollection(String id) async {
    final collections = getCollections();
    final before = collections.length;
    collections.removeWhere((c) => c.id == id);
    if (collections.length == before) return false;
    await _write(collections);
    return true;
  }

  /// Adds an exact Unicode string/glyph to a collection if not already present.
  Future<bool> addItem(String id, String symbol) async {
    if (symbol.isEmpty) return false;
    final collections = getCollections();
    final index = collections.indexWhere((c) => c.id == id);
    if (index < 0) return false;
    final current = collections[index];
    if (current.items.contains(symbol)) return false;
    collections[index] = current.copyWith(
      items: [...current.items, symbol],
      updatedAt: DateTime.now(),
    );
    await _write(collections);
    return true;
  }

  Future<bool> removeItem(String id, String symbol) async {
    final collections = getCollections();
    final index = collections.indexWhere((c) => c.id == id);
    if (index < 0) return false;
    final current = collections[index];
    final nextItems = List<String>.from(current.items)..remove(symbol);
    if (nextItems.length == current.items.length) return false;
    collections[index] = current.copyWith(
      items: nextItems,
      updatedAt: DateTime.now(),
    );
    await _write(collections);
    return true;
  }

  String exportJson() {
    final payload = {
      'format': _exportFormat,
      'version': _exportVersion,
      'collections': getCollections().map((c) => c.toJson()).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// Imports collections from JSON produced by [exportJson]. Returns the number
  /// of collections added or updated. Throws [FormatException] on invalid data.
  Future<int> importJson(String raw, {bool merge = true}) async {
    final dynamic decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Expected a JSON object');
    }
    final format = decoded['format'];
    if (format != null && format != _exportFormat) {
      throw const FormatException('Unrecognized collection export format');
    }
    final list = decoded['collections'];
    if (list is! List<dynamic>) {
      throw const FormatException('Missing collections list');
    }
    final incoming = <SymbolCollection>[];
    for (final entry in list) {
      if (entry is! Map<String, dynamic>) {
        throw const FormatException('Invalid collection entry');
      }
      incoming.add(SymbolCollection.fromJson(entry));
    }

    if (!merge) {
      await _write(incoming);
      return incoming.length;
    }

    final existing = getCollections();
    var touched = 0;
    for (final inc in incoming) {
      final idx = existing.indexWhere((c) => c.id == inc.id);
      if (idx >= 0) {
        final mergedItems = List<String>.from(existing[idx].items);
        for (final item in inc.items) {
          if (item.isNotEmpty && !mergedItems.contains(item)) {
            mergedItems.add(item);
          }
        }
        existing[idx] = existing[idx].copyWith(
          name: inc.name,
          items: mergedItems,
          updatedAt: inc.updatedAt,
        );
      } else {
        existing.add(inc);
      }
      touched++;
    }
    await _write(existing);
    return touched;
  }

  Future<void> _write(List<SymbolCollection> collections) =>
      _preferences.setString(
        _storageKey,
        jsonEncode(collections.map((c) => c.toJson()).toList()),
      );
}
