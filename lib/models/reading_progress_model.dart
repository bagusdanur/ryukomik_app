import '../core/constants/manga_source.dart';

class ReadingProgressModel {
  final String chapterSlug;
  final MangaSource source;
  final double progress;
  final int pageIndex;
  final bool continuousMode;
  final bool finished;
  final DateTime updatedAt;

  const ReadingProgressModel({
    required this.chapterSlug,
    this.source = MangaSource.defaultSource,
    required this.progress,
    required this.pageIndex,
    required this.continuousMode,
    required this.finished,
    required this.updatedAt,
  });

  factory ReadingProgressModel.fromMap(Map<dynamic, dynamic> map) {
    return ReadingProgressModel(
      chapterSlug: map['chapterSlug']?.toString() ?? '',
      source: MangaSource.fromValue(map['source']?.toString()),
      progress: double.tryParse(map['progress']?.toString() ?? '') ?? 0,
      pageIndex: int.tryParse(map['pageIndex']?.toString() ?? '') ?? 0,
      continuousMode: map['continuousMode'] == true,
      finished: map['finished'] == true,
      updatedAt:
          DateTime.tryParse(map['updatedAt']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'chapterSlug': chapterSlug,
      'source': source.path,
      'progress': progress.clamp(0.0, 1.0),
      'pageIndex': pageIndex,
      'continuousMode': continuousMode,
      'finished': finished,
      'updatedAt': updatedAt.toIso8601String(),
    };
  }
}
