import 'package:hive/hive.dart';

import '../constants/manga_source.dart';
import '../constants/storage_boxes.dart';
import '../../models/reading_progress_model.dart';

class ReadingProgressStorage {
  static Box get _box => Hive.box(StorageBoxes.readingProgress);

  static ReadingProgressModel? get(
    String chapterSlug, {
    MangaSource source = MangaSource.defaultSource,
  }) {
    var raw = _box.get(_key(source, chapterSlug));
    raw ??= source == MangaSource.defaultSource ? _box.get(chapterSlug) : null;
    if (raw is! Map) return null;
    return ReadingProgressModel.fromMap(raw);
  }

  static Future<void> save(ReadingProgressModel item) async {
    if (item.chapterSlug.isEmpty) return;
    await _box.put(_key(item.source, item.chapterSlug), item.toMap());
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
