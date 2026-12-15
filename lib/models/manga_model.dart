import '../core/constants/manga_source.dart';

class MangaModel {
  final String title;
  final String image;
  final String chapter;
  final String origin;
  final String genre;
  final String waktu;
  final String slug;
  final MangaSource source;

  MangaModel({
    required this.title,
    required this.image,
    required this.chapter,
    required this.origin,
    required this.genre,
    required this.waktu,
    required this.slug,
    this.source = MangaSource.defaultSource,
  });

  factory MangaModel.fromJson(
    Map<String, dynamic> json, {
    MangaSource source = MangaSource.defaultSource,
  }) {
    return MangaModel(
      title: json['title']?.toString() ?? '',

      image: json['image']?.toString() ?? '',

      chapter: json['chapter_terbaru']?.toString() ?? '',

      origin: json['origin']?.toString() ?? '',

      genre: json['genre']?.toString() ?? json['type_genre']?.toString() ?? '',

      waktu:
          json['waktu']?.toString() ??
          json['update']?.toString() ??
          json['info']?.toString() ??
          '',

      slug:
          json['slug']?.toString() ??
          _slugFromLink(
            json['link']?.toString() ??
                json['detailLink']?.toString() ??
                json['detail_link']?.toString() ??
                json['url']?.toString() ??
                json['href']?.toString() ??
                '',
          ),
      source: source,
    );
  }

  static String _slugFromLink(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return '';

    final parsed = Uri.tryParse(trimmed);
    final segments =
        parsed?.pathSegments
            .where(
              (part) =>
                  part.isNotEmpty &&
                  part != 'manga' &&
                  part != 'komik' &&
                  part != 'detail',
            )
            .toList() ??
        [];

    if (segments.isNotEmpty) {
      return segments.last;
    }

    final parts = trimmed.split('/').where((part) => part.isNotEmpty).toList();
    return parts.isEmpty ? trimmed : parts.last;
  }
}
