import 'package:hive/hive.dart';

import '../constants/manga_source.dart';
import '../constants/storage_boxes.dart';
import '../../models/reading_history_model.dart';

class HistoryStorage {
  static const int _maxItems = 50;

  static Box get _box => Hive.box(StorageBoxes.readingHistory);

  static List<ReadingHistoryModel> getAll() {
    final deduped = <String, ReadingHistoryModel>{};
    for (final raw in _box.values.whereType<Map>()) {
      final item = ReadingHistoryModel.fromMap(raw);
      final key = _key(item.source, item.chapterSlug);
      final existing = deduped[key];
      if (existing == null || !existing.updatedAt.isAfter(item.updatedAt)) {
        deduped[key] = item;
      }
    }
    final items = deduped.values.toList();

    items.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return items;
  }

  static ReadingHistoryModel? getLatestForManga(
    String mangaSlug, {
    MangaSource source = MangaSource.defaultSource,
  }) {
    if (mangaSlug.isEmpty) return null;

    final matches = getAll()
        .where((item) => item.mangaSlug == mangaSlug && item.source == source)
        .toList();

    if (matches.isEmpty) return null;
    return matches.first;
  }

  static Future<void> save(ReadingHistoryModel item) async {
    if (item.chapterSlug.isEmpty) return;

    final nextItem = item.copyWith(updatedAt: DateTime.now());
    await _box.put(
      _key(nextItem.source, nextItem.chapterSlug),
      nextItem.toMap(),
    );
    await _trim();
  }

  static Future<void> restore(ReadingHistoryModel item) async {
    if (item.chapterSlug.isEmpty) return;

    await _box.put(_key(item.source, item.chapterSlug), item.toMap());
    await _trim();
  }

  static Future<void> remove(
    String chapterSlug, {
    MangaSource source = MangaSource.defaultSource,
  }) async {
    await _box.delete(_key(source, chapterSlug));
    if (source == MangaSource.defaultSource) {
      await _box.delete(chapterSlug);
    }
  }

  static Future<void> clear() async {
    await _box.clear();
  }

  static Future<void> _trim() async {
    final items = getAll();
    if (items.length <= _maxItems) return;

    for (final item in items.skip(_maxItems)) {
      await remove(item.chapterSlug, source: item.source);
    }
  }

  static String keyFor(
    String chapterSlug, {
    MangaSource source = MangaSource.defaultSource,
  }) {
    return _key(source, chapterSlug);
  }

  static String _key(MangaSource source, String slug) {
    return '${source.path}:$slug';
  }
}
