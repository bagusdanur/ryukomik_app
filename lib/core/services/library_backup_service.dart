import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/bookmark_model.dart';
import '../../models/reading_history_model.dart';
import '../constants/manga_source.dart';
import '../storage/bookmark_storage.dart';
import '../storage/history_storage.dart';

class LibraryBackupResult {
  final int bookmarkCount;
  final int historyCount;

  const LibraryBackupResult({
    required this.bookmarkCount,
    required this.historyCount,
  });

  int get totalCount => bookmarkCount + historyCount;
}

class LibraryBackupService {
  const LibraryBackupService();

  SupabaseClient get _client => Supabase.instance.client;

  Future<LibraryBackupResult> createBackup() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw const AuthException('Login dulu untuk backup data.');
    }

    final bookmarks = BookmarkStorage.getAll();
    final history = HistoryStorage.getAll();

    await _client.from('user_bookmarks').delete().eq('user_id', user.id);
    await _client.from('user_reading_history').delete().eq('user_id', user.id);

    if (bookmarks.isNotEmpty) {
      await _client
          .from('user_bookmarks')
          .insert(
            bookmarks.map((item) => _bookmarkToRow(user.id, item)).toList(),
          );
    }

    if (history.isNotEmpty) {
      await _client
          .from('user_reading_history')
          .insert(history.map((item) => _historyToRow(user.id, item)).toList());
    }

    return LibraryBackupResult(
      bookmarkCount: bookmarks.length,
      historyCount: history.length,
    );
  }

  Future<LibraryBackupResult> restoreBackup() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw const AuthException('Login dulu untuk restore data.');
    }

    final bookmarkRows = await _client
        .from('user_bookmarks')
        .select()
        .eq('user_id', user.id)
        .order('updated_at', ascending: false);
    final historyRows = await _client
        .from('user_reading_history')
        .select()
        .eq('user_id', user.id)
        .order('updated_at', ascending: false);

    for (final row in bookmarkRows) {
      await BookmarkStorage.save(_bookmarkFromRow(row));
    }

    for (final row in historyRows) {
      await HistoryStorage.restore(_historyFromRow(row));
    }

    return LibraryBackupResult(
      bookmarkCount: bookmarkRows.length,
      historyCount: historyRows.length,
    );
  }
}

Map<String, dynamic> _bookmarkToRow(String userId, BookmarkModel item) {
  return {
    'user_id': userId,
    'slug': item.slug,
    'source': item.source.path,
    'title': item.title,
    'thumbnail': item.thumbnail,
    'type': item.type,
    'status': item.status,
    'chapter_count': item.chapterCount,
    'updated_at': item.updatedAt.toIso8601String(),
    'synced_at': DateTime.now().toIso8601String(),
  };
}

Map<String, dynamic> _historyToRow(String userId, ReadingHistoryModel item) {
  return {
    'user_id': userId,
    'chapter_slug': item.chapterSlug,
    'source': item.source.path,
    'manga_slug': item.mangaSlug,
    'manga_title': item.mangaTitle,
    'thumbnail': item.thumbnail,
    'chapter_title': item.chapterTitle,
    'updated_at': item.updatedAt.toIso8601String(),
    'synced_at': DateTime.now().toIso8601String(),
  };
}

BookmarkModel _bookmarkFromRow(Map<dynamic, dynamic> row) {
  return BookmarkModel(
    title: row['title']?.toString() ?? '',
    slug: row['slug']?.toString() ?? '',
    source: MangaSource.fromValue(row['source']?.toString()),
    thumbnail: row['thumbnail']?.toString() ?? '',
    type: row['type']?.toString() ?? '',
    status: row['status']?.toString() ?? '',
    chapterCount: int.tryParse(row['chapter_count']?.toString() ?? '') ?? 0,
    updatedAt: _dateFromRow(row['updated_at']),
  );
}

ReadingHistoryModel _historyFromRow(Map<dynamic, dynamic> row) {
  return ReadingHistoryModel(
    mangaTitle: row['manga_title']?.toString() ?? '',
    mangaSlug: row['manga_slug']?.toString() ?? '',
    source: MangaSource.fromValue(row['source']?.toString()),
    thumbnail: row['thumbnail']?.toString() ?? '',
    chapterTitle: row['chapter_title']?.toString() ?? '',
    chapterSlug: row['chapter_slug']?.toString() ?? '',
    updatedAt: _dateFromRow(row['updated_at']),
  );
}

DateTime _dateFromRow(dynamic value) {
  return DateTime.tryParse(value?.toString() ?? '') ??
      DateTime.fromMillisecondsSinceEpoch(0);
}
