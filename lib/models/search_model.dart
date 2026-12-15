import '../core/constants/manga_source.dart';

class SearchModel {
  final String title;
  final String image;
  final String update;
  final String detailLink;
  final MangaSource source;

  SearchModel({
    required this.title,
    required this.image,
    required this.update,
    required this.detailLink,
    this.source = MangaSource.defaultSource,
  });

  factory SearchModel.fromJson(
    Map<String, dynamic> json, {
    MangaSource source = MangaSource.defaultSource,
  }) {
    return SearchModel(
      title: json['title']?.toString() ?? '',

      image: json['image']?.toString() ?? '',

      update: json['update']?.toString() ?? '',

      detailLink:
          json['detail_link']?.toString() ??
          json['link']?.toString() ??
          json['slug']?.toString() ??
          '',
      source: source,
    );
  }
}
