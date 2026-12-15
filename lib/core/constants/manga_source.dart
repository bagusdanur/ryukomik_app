enum MangaSource {
  kiryuu('kiryuu', 'Source A'),
  komiku('komiku', 'Source B'),
  sekte('sekte', '18+ C'),
  doujindesu('doujindesu', '18+ D');

  final String path;
  final String label;

  const MangaSource(this.path, this.label);

  static const MangaSource defaultSource = MangaSource.kiryuu;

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
