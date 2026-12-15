enum MangaSourceGroup { manga, adult }

enum MangaSource {
  kiryuu('kiryuu', '1', MangaSourceGroup.manga, 1),
  josei('josei', '2', MangaSourceGroup.manga, 2),
  luvyaa('luvyaa', '3', MangaSourceGroup.manga, 3),
  komiku('komiku', '4', MangaSourceGroup.manga, 4),
  komikid('komikid', '5', MangaSourceGroup.manga, 5),
  sekte('sekte', '7', MangaSourceGroup.adult, 7),
  doujindesu('doujindesu', '8', MangaSourceGroup.adult, 8);

  final String path;
  final String label;
  final MangaSourceGroup group;
  final int order;

  const MangaSource(this.path, this.label, this.group, this.order);

  static const MangaSource defaultSource = MangaSource.kiryuu;

  bool get isAdult => group == MangaSourceGroup.adult;

  String get displayName => isAdult ? '18+ $label' : 'Source $label';

  static List<MangaSource> get mangaSources => values
      .where((source) => source.group == MangaSourceGroup.manga)
      .toList(growable: false)
    ..sort((a, b) => a.order.compareTo(b.order));

  static List<MangaSource> get adultSources => values
      .where((source) => source.group == MangaSourceGroup.adult)
      .toList(growable: false)
    ..sort((a, b) => a.order.compareTo(b.order));

  static MangaSource fromValue(String? value) {
    final normalized = value?.trim().toLowerCase();
    for (final source in MangaSource.values) {
      if (source.path == normalized || source.name == normalized) {
        return source;
      }
    }
    return defaultSource;
  }
}
