import '../core/constants/manga_source.dart';

enum NotificationType {
  chapterUpdate('Update Chapter'),
  announcement('Pengumuman'),
  system('Sistem');

  final String label;
  const NotificationType(this.label);
}

class AppNotificationModel {
  final String id;
  final String title;
  final String message;
  final NotificationType type;
  final DateTime createdAt;
  final bool isRead;
  final String? mangaSlug;
  final MangaSource mangaSource;
  final String? mangaTitle;
  final String? mangaImage;
  final String? chapterSlug;
  final String? chapterTitle;

  const AppNotificationModel({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    required this.createdAt,
    this.isRead = false,
    this.mangaSlug,
    this.mangaSource = MangaSource.defaultSource,
    this.mangaTitle,
    this.mangaImage,
    this.chapterSlug,
    this.chapterTitle,
  });

  AppNotificationModel copyWith({
    String? id,
    String? title,
    String? message,
    NotificationType? type,
    DateTime? createdAt,
    bool? isRead,
    String? mangaSlug,
    MangaSource? mangaSource,
    String? mangaTitle,
    String? mangaImage,
    String? chapterSlug,
    String? chapterTitle,
  }) {
    return AppNotificationModel(
      id: id ?? this.id,
      title: title ?? this.title,
      message: message ?? this.message,
      type: type ?? this.type,
      createdAt: createdAt ?? this.createdAt,
      isRead: isRead ?? this.isRead,
      mangaSlug: mangaSlug ?? this.mangaSlug,
      mangaSource: mangaSource ?? this.mangaSource,
      mangaTitle: mangaTitle ?? this.mangaTitle,
      mangaImage: mangaImage ?? this.mangaImage,
      chapterSlug: chapterSlug ?? this.chapterSlug,
      chapterTitle: chapterTitle ?? this.chapterTitle,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'message': message,
      'type': type.name,
      'createdAt': createdAt.toIso8601String(),
      'isRead': isRead,
      'mangaSlug': mangaSlug,
      'mangaSource': mangaSource.path,
      'mangaTitle': mangaTitle,
      'mangaImage': mangaImage,
      'chapterSlug': chapterSlug,
      'chapterTitle': chapterTitle,
    };
  }

  factory AppNotificationModel.fromMap(Map<dynamic, dynamic> map) {
    final typeName = map['type']?.toString();
    final type = NotificationType.values.firstWhere(
      (e) => e.name == typeName,
      orElse: () => NotificationType.system,
    );

    return AppNotificationModel(
      id: map['id']?.toString() ?? '',
      title: map['title']?.toString() ?? '',
      message: map['message']?.toString() ?? '',
      type: type,
      createdAt:
          DateTime.tryParse(map['createdAt']?.toString() ?? '') ??
          DateTime.now(),
      isRead: map['isRead'] == true,
      mangaSlug: map['mangaSlug']?.toString(),
      mangaSource: MangaSource.fromValue(map['mangaSource']?.toString()),
      mangaTitle: map['mangaTitle']?.toString(),
      mangaImage: map['mangaImage']?.toString(),
      chapterSlug: map['chapterSlug']?.toString(),
      chapterTitle: map['chapterTitle']?.toString(),
    );
  }
}
