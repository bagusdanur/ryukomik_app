class DetailModel {
  final String title;
  final String thumbnail;
  final String type;
  final String status;
  final String synopsis;
  final String info;
  final List<String> genres;
  final List<ChapterModel> chapters;

  DetailModel({
    required this.title,
    required this.thumbnail,
    required this.type,
    required this.status,
    required this.synopsis,
    required this.info,
    required this.genres,
    required this.chapters,
  });

  factory DetailModel.fromJson(Map<String, dynamic> json) {
    return DetailModel(
      title: json['title'] ?? '',
      thumbnail: json['thumbnail'] ?? '',
      type: json['type'] ?? '',
      status: json['status'] ?? '',
      synopsis: json['synopsis'] ?? '',
      info: json['info'] ?? '',
      genres: List<String>.from(json['genres'] ?? []),

      chapters: (json['chapters'] as List)
          .map((e) => ChapterModel.fromJson(e))
          .toList(),
    );
  }
}

class ChapterModel {
  final String title;
  final String slug;
  final String link;
  final String date;

  ChapterModel({
    required this.title,
    required this.slug,
    required this.link,
    required this.date,
  });

  factory ChapterModel.fromJson(Map<String, dynamic> json) {
    return ChapterModel(
      title: json['title'] ?? '',
      slug: json['slug'] ?? '',
      link: json['link'] ?? '',
      date: json['date'] ?? '',
    );
  }
}
