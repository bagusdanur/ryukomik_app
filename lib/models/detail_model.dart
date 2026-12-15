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

  /// True when the raw [chapters] list is already ordered newest-first
  /// (e.g. Ch 40 -> Ch 1). Falls back to newest-first if numbers cannot be compared.
  bool get isChaptersDescending {
    if (chapters.length < 2) return true;
    final firstNum = _chapterNumber(chapters.first.title);
    final lastNum = _chapterNumber(chapters.last.title);
    if (firstNum != null && lastNum != null && firstNum != lastNum) {
      return firstNum > lastNum;
    }
    return true;
  }

  List<ChapterModel> get chaptersNewestFirst {
    if (chapters.length < 2) return chapters;
    return isChaptersDescending ? chapters : chapters.reversed.toList();
  }

  List<ChapterModel> get chaptersOldestFirst {
    if (chapters.length < 2) return chapters;
    return isChaptersDescending ? chapters.reversed.toList() : chapters;
  }

  ChapterModel? get firstChapter =>
      chapters.isEmpty ? null : chaptersOldestFirst.first;

  ChapterModel? get latestChapter =>
      chapters.isEmpty ? null : chaptersNewestFirst.first;

  static double? _chapterNumber(String title) {
    final match = RegExp(
      r'(?:chapter|chap|ch\.?)\s*([0-9]+(?:\.[0-9]+)?)',
      caseSensitive: false,
    ).firstMatch(title);
    if (match != null) {
      return double.tryParse(match.group(1)!);
    }
    final fallback = RegExp(r'([0-9]+(?:\.[0-9]+)?)').firstMatch(title);
    return fallback == null ? null : double.tryParse(fallback.group(1)!);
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
