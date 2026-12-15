class ChapterReaderModel {
  final String title;
  final String prev;
  final String next;
  final List<String> images;

  ChapterReaderModel({
    required this.title,
    required this.prev,
    required this.next,
    required this.images,
  });

  factory ChapterReaderModel.fromJson(Map<String, dynamic> json) {
    return ChapterReaderModel(
      title: json['currentChapter'] ?? '',
      prev: json['prev'] ?? '',
      next: json['next'] ?? '',
      images: List<String>.from(json['images'] ?? []),
    );
  }
}
