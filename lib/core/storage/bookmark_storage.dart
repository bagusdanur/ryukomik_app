import 'package:hive/hive.dart';

import '../constants/manga_source.dart';
import '../constants/storage_boxes.dart';
import '../../models/bookmark_model.dart';

class BookmarkStorage {
  static Box get _box => Hive.box(StorageBoxes.bookmarks);

  static List<BookmarkModel> getAll() {
    final deduped = <String, BookmarkModel>{};
    for (final raw in _box.values.whereType<Map>()) {
      final item = BookmarkModel.fromMap(raw);
      final key = _key(item.source, item.slug);
      final existing = deduped[key];
      if (existing == null || !existing.updatedAt.isAfter(item.updatedAt)) {
        deduped[key] = item;
      }
    }
    final items = deduped.values.toList();
    items.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return items;
  }

  static bool contains(
    String slug, {
    MangaSource source = MangaSource.defaultSource,
  }) {
    if (slug.isEmpty) return false;
    return _box.containsKey(_key(source, slug)) ||
        (source == MangaSource.defaultSource && _box.containsKey(slug));
  }

  static Future<void> save(BookmarkModel item) async {
    if (item.slug.isEmpty) return;
    await _box.put(_key(item.source, item.slug), item.toMap());
  }

  static Future<void> remove(
    String slug, {
    MangaSource source = MangaSource.defaultSource,
  }) async {
    await _box.delete(_key(source, slug));
    if (source == MangaSource.defaultSource) {
      await _box.delete(slug);
    }
  }

  static Future<void> toggle(BookmarkModel item) async {
    if (contains(item.slug, source: item.source)) {
      await remove(item.slug, source: item.source);
      return;
    }

    await save(item);
  }

  static String keyFor(
    String slug, {
    MangaSource source = MangaSource.defaultSource,
  }) {
    return _key(source, slug);
  }

  static String _key(MangaSource source, String slug) {
    return '${source.path}:$slug';
  }
}
