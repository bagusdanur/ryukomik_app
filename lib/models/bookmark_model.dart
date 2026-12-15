import '../core/constants/manga_source.dart';

class BookmarkModel {
  final String title;
  final String slug;
  final MangaSource source;
  final String thumbnail;
  final String type;
  final String status;
  final int chapterCount;
  final DateTime updatedAt;

  const BookmarkModel({
    required this.title,
    required this.slug,
    this.source = MangaSource.defaultSource,
    required this.thumbnail,
    required this.type,
    required this.status,
    required this.chapterCount,
    required this.updatedAt,
  });

  factory BookmarkModel.fromMap(Map<dynamic, dynamic> map) {
    return BookmarkModel(
      title: map['title']?.toString() ?? '',
      slug: map['slug']?.toString() ?? '',
      source: MangaSource.fromValue(map['source']?.toString()),
      thumbnail: map['thumbnail']?.toString() ?? '',
      type: map['type']?.toString() ?? '',
      status: map['status']?.toString() ?? '',
      chapterCount: int.tryParse(map['chapterCount']?.toString() ?? '') ?? 0,
      updatedAt:
          DateTime.tryParse(map['updatedAt']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'slug': slug,
      'source': source.path,
      'thumbnail': thumbnail,
      'type': type,
      'status': status,
      'chapterCount': chapterCount,
      'updatedAt': updatedAt.toIso8601String(),
    };
  }
}
