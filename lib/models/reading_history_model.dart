import '../core/constants/manga_source.dart';

class ReadingHistoryModel {
  final String mangaTitle;
  final String mangaSlug;
  final MangaSource source;
  final String thumbnail;
  final String chapterTitle;
  final String chapterSlug;
  final DateTime updatedAt;

  const ReadingHistoryModel({
    required this.mangaTitle,
    required this.mangaSlug,
    this.source = MangaSource.defaultSource,
    required this.thumbnail,
    required this.chapterTitle,
    required this.chapterSlug,
    required this.updatedAt,
  });

  factory ReadingHistoryModel.fromMap(Map<dynamic, dynamic> map) {
    return ReadingHistoryModel(
      mangaTitle: map['mangaTitle']?.toString() ?? '',
      mangaSlug: map['mangaSlug']?.toString() ?? '',
      source: MangaSource.fromValue(map['source']?.toString()),
      thumbnail: map['thumbnail']?.toString() ?? '',
      chapterTitle: map['chapterTitle']?.toString() ?? '',
      chapterSlug: map['chapterSlug']?.toString() ?? '',
      updatedAt:
          DateTime.tryParse(map['updatedAt']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'mangaTitle': mangaTitle,
      'mangaSlug': mangaSlug,
      'source': source.path,
      'thumbnail': thumbnail,
      'chapterTitle': chapterTitle,
      'chapterSlug': chapterSlug,
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  ReadingHistoryModel copyWith({
    String? mangaTitle,
    String? mangaSlug,
    MangaSource? source,
    String? thumbnail,
    String? chapterTitle,
    String? chapterSlug,
    DateTime? updatedAt,
  }) {
    return ReadingHistoryModel(
      mangaTitle: mangaTitle ?? this.mangaTitle,
      mangaSlug: mangaSlug ?? this.mangaSlug,
      source: source ?? this.source,
      thumbnail: thumbnail ?? this.thumbnail,
      chapterTitle: chapterTitle ?? this.chapterTitle,
      chapterSlug: chapterSlug ?? this.chapterSlug,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
