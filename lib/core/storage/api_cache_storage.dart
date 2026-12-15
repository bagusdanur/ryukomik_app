import 'package:hive/hive.dart';

import '../constants/storage_boxes.dart';

class ApiCacheStorage {
  static const int _maxItems = 120;

  static Box get _box => Hive.box(StorageBoxes.apiCache);

  static String? getFresh(String key, Duration maxAge) {
    final cached = _getEntry(key);
    if (cached == null) return null;

    final cachedAt = DateTime.tryParse(cached['cachedAt']?.toString() ?? '');
    final body = cached['body']?.toString();

    if (cachedAt == null || body == null || body.isEmpty) return null;

    final age = DateTime.now().difference(cachedAt);
    if (age > maxAge) return null;

    return body;
  }

  static String? getStale(String key) {
    final cached = _getEntry(key);
    final body = cached?['body']?.toString();
    return body == null || body.isEmpty ? null : body;
  }

  static Future<void> save(String key, String body) async {
    if (key.isEmpty || body.isEmpty) return;

    await _box.put(key, {
      'body': body,
      'cachedAt': DateTime.now().toIso8601String(),
    });
    await _trim();
  }

  static Future<int> clear() async {
    final count = _box.length;
    await _box.clear();
    return count;
  }

  static int sizeBytes() {
    var total = 0;

    for (final key in _box.keys) {
      final cached = _getEntry(key.toString());
      final body = cached?['body']?.toString();
      if (body == null || body.isEmpty) continue;
      total += body.length * 2;
    }

    return total;
  }

  static Map<dynamic, dynamic>? _getEntry(String key) {
    final cached = _box.get(key);
    return cached is Map ? cached : null;
  }

  static Future<void> _trim() async {
    if (_box.length <= _maxItems) return;

    final entries = _box.keys.map((key) {
      final cached = _getEntry(key.toString());
      final cachedAt =
          DateTime.tryParse(cached?['cachedAt']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0);
      return MapEntry(key, cachedAt);
    }).toList();

    entries.sort((a, b) => a.value.compareTo(b.value));

    for (final entry in entries.take(_box.length - _maxItems)) {
      await _box.delete(entry.key);
    }
  }
}
