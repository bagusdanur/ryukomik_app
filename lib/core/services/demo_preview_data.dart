import '../../models/chapter_reader_model.dart';
import '../../models/detail_model.dart';
import '../../models/manga_model.dart';
import '../../models/search_model.dart';
import '../constants/manga_source.dart';

class DemoPreviewData {
  static const String slugPrefix = 'preview-';
  static const String imagePrefix = 'preview://';

  static bool isPreviewSlug(String slug) {
    return slug.trim().toLowerCase().startsWith(slugPrefix);
  }

  static bool isPreviewImage(String url) {
    return url.trim().toLowerCase().startsWith(imagePrefix);
  }

  static final List<_PreviewComicSpec> _catalog = [
    const _PreviewComicSpec(
      id: 'pedang-bayangan',
      title: 'Pedang Bayangan: Kebangkitan Kaisar',
      origin: 'Manhwa',
      status: 'Ongoing',
      genres: ['Action', 'Fantasy', 'Martial Arts', 'Reincarnation'],
      waktu: '12 menit lalu',
      chapterCount: 12,
      info: 'Artis Studio Ryu · Adaptasi Webnovel Populer',
      synopsis:
          'Setelah dikhianati oleh tujuh sekte besar di puncak Gunung Hitam, pendekar terkuat Jin Ryuga terbangun kembali sepuluh tahun ke masa lalu sebagai murid rendahan. Dengan ingatan teknik pedang surgawi dan rahasia gerbang dimensi, ia bersumpah menulis ulang takdir seluruh benua.\n\nIni adalah komik contoh (Mode Preview) agar kamu bisa melihat langsung tampilan Home, Detail Komik, Daftar Chapter, Bookmark, Riwayat Baca, dan halaman Reader meskipun server backend sedang gangguan.',
    ),
    const _PreviewComicSpec(
      id: 'akademi-naga-merah',
      title: 'Akademi Naga Merah',
      origin: 'Manga',
      status: 'Ongoing',
      genres: ['Action', 'Shounen', 'School Life', 'Supernatural'],
      waktu: '38 menit lalu',
      chapterCount: 10,
      info: 'Ryukomik Preview · Edisi Mingguan',
      synopsis:
          'Di kota terapung tempat para pengendali api berlatih menjaga segel dunia, seorang siswa kelas bawah tanpa sihir justru membangkitkan bara naga kuno yang telah lama hilang. Bersama rekan satu timnya, ia harus bertahan di turnamen akademi yang penuh konspirasi.\n\nKamu bisa mencoba fitur bookmark, pencarian chapter, dan membaca halaman chapter langsung dari mode preview ini.',
    ),
    const _PreviewComicSpec(
      id: 'kronik-kaisar-langit',
      title: 'Kronik Kaisar Langit Abadi',
      origin: 'Manhua',
      status: 'Ongoing',
      genres: ['Fantasy', 'Adventure', 'Cultivation', 'Action'],
      waktu: '1 jam lalu',
      chapterCount: 10,
      info: 'Ryukomik Preview · Full Color',
      synopsis:
          'Menembus sembilan alam kultivasi demi memulihkan klan yang runtuh, Lin Chen menemukan gulungan bintang kuno di dasar jurang kabut. Setiap halaman gulungan membuka jalur kultivasi terlarang yang mengguncang seluruh kekaisaran langit.',
    ),
    const _PreviewComicSpec(
      id: 'pemburu-gerbang-s',
      title: 'Pemburu Gerbang Rank-S',
      origin: 'Manhwa',
      status: 'Ongoing',
      genres: ['Action', 'Sci-Fi', 'Dungeon', 'Fantasy'],
      waktu: '2 jam lalu',
      chapterCount: 10,
      info: 'Ryukomik Preview · Manhwa Populer',
      synopsis:
          'Ketika retakan dimensi muncul di tengah kota metropolitan, hanya segelintir pemburu yang mampu menutupnya. Seo Minho, seorang kurir biasa, mendadak terhubung dengan sistem rahasia yang memungkinkannya melihat titik lemah setiap bos dungeon.',
    ),
    const _PreviewComicSpec(
      id: 'pendekar-senja',
      title: 'Pendekar Senja di Negeri Kabut',
      origin: 'Manga',
      status: 'Tamat',
      genres: ['Adventure', 'Drama', 'Historical', 'Mystery'],
      waktu: '4 jam lalu',
      chapterCount: 8,
      info: 'Ryukomik Preview · Tamat',
      synopsis:
          'Seorang ronin tanpa nama menyusuri desa-desa berkabut untuk melacak asal pedang terkutuk yang merenggut ingatan masa kecilnya. Di balik setiap pertarungan, tersimpan rahasia kelam tentang jatuhnya keshogunan utara.',
    ),
    const _PreviewComicSpec(
      id: 'rahasia-menara-abadi',
      title: 'Rahasia Menara Abadi Lantai 100',
      origin: 'Manhua',
      status: 'Ongoing',
      genres: ['Isekai', 'Fantasy', 'Comedy', 'Adventure'],
      waktu: '6 jam lalu',
      chapterCount: 9,
      info: 'Ryukomik Preview · Update Cepat',
      synopsis:
          'Terjebak di dalam menara misterius yang hanya bisa keluar setelah menaklukkan lantai ke-100, seorang alkemis pemula justru memanfaatkan resep ramuan aneh dan strategi tak terduga untuk mengalahkan para penjaga legendaris.',
    ),
  ];

  static Map<String, List<MangaModel>> homeData({
    MangaSource source = MangaSource.defaultSource,
  }) {
    final all = _catalog.map((spec) => spec.toMangaModel(source)).toList();
    final manga = _catalog
        .where((s) => s.origin == 'Manga')
        .map((s) => s.toMangaModel(source))
        .toList();
    final manhwa = _catalog
        .where((s) => s.origin == 'Manhwa')
        .map((s) => s.toMangaModel(source))
        .toList();
    final manhua = _catalog
        .where((s) => s.origin == 'Manhua')
        .map((s) => s.toMangaModel(source))
        .toList();

    return {
      'terbaru': all,
      'populerManga': [...manga, ...manhwa.take(2)],
      'populerManhwa': [...manhwa, ...manga.take(2)],
      'populerManhua': [...manhua, ...manhwa.take(2)],
    };
  }

  static List<MangaModel> terbaruList({
    MangaSource source = MangaSource.defaultSource,
    String? tipe,
    String? genre,
    String? status,
    String? orderby,
  }) {
    Iterable<_PreviewComicSpec> list = _catalog;

    if (tipe != null && tipe.trim().isNotEmpty) {
      final t = tipe.trim().toLowerCase();
      list = list.where((s) => s.origin.toLowerCase() == t);
    }

    if (genre != null && genre.trim().isNotEmpty) {
      final g = genre.trim().toLowerCase();
      list = list.where(
        (s) => s.genres.any((item) => item.toLowerCase().contains(g)),
      );
    }

    if (status != null && status.trim().isNotEmpty) {
      final st = status.trim().toLowerCase();
      list = list.where((s) {
        if (st == 'end') return s.status.toLowerCase() == 'tamat';
        return s.status.toLowerCase() == st;
      });
    }

    final models = list.map((s) => s.toMangaModel(source)).toList();
    if (orderby == 'title') {
      models.sort((a, b) => a.title.compareTo(b.title));
    }
    return models;
  }

  static List<SearchModel> searchList(
    String query, {
    MangaSource source = MangaSource.defaultSource,
  }) {
    final q = query.trim().toLowerCase();
    return _catalog
        .where(
          (s) =>
              q.isEmpty ||
              s.title.toLowerCase().contains(q) ||
              s.origin.toLowerCase().contains(q) ||
              s.genres.any((g) => g.toLowerCase().contains(q)),
        )
        .map(
          (s) => SearchModel(
            title: s.title,
            image: s.coverUrl,
            update: 'Chapter ${s.chapterCount} · ${s.origin}',
            detailLink: s.slug,
            source: source,
          ),
        )
        .toList();
  }

  static DetailModel detailFor(String slug) {
    final cleanId = slug.startsWith(slugPrefix)
        ? slug.substring(slugPrefix.length)
        : slug;
    final spec = _catalog.firstWhere(
      (item) => item.id == cleanId,
      orElse: () => _catalog.first,
    );

    final chapters = List<ChapterModel>.generate(spec.chapterCount, (index) {
      final number = index + 1;
      final daysAgo = spec.chapterCount - number;
      final dateLabel = daysAgo == 0
          ? 'Hari ini'
          : daysAgo == 1
          ? 'Kemarin'
          : '$daysAgo hari lalu';

      return ChapterModel(
        title: 'Chapter $number',
        slug: '${spec.slug}-ch-$number',
        link: '${spec.slug}-ch-$number',
        date: dateLabel,
      );
    });

    return DetailModel(
      title: spec.title,
      thumbnail: spec.coverUrl,
      type: spec.origin,
      status: spec.status,
      synopsis: spec.synopsis,
      info: spec.info,
      genres: spec.genres,
      chapters: chapters,
    );
  }

  static ChapterReaderModel chapterFor(String chapterSlug) {
    final match = RegExp(r'^preview-(.+)-ch-(\d+)$').firstMatch(chapterSlug);
    final comicId = match?.group(1) ?? _catalog.first.id;
    final chapterNum = int.tryParse(match?.group(2) ?? '1') ?? 1;

    final spec = _catalog.firstWhere(
      (item) => item.id == comicId,
      orElse: () => _catalog.first,
    );
    final clampedChapter = chapterNum.clamp(1, spec.chapterCount);

    final prevSlug = clampedChapter > 1
        ? '${spec.slug}-ch-${clampedChapter - 1}'
        : '';
    final nextSlug = clampedChapter < spec.chapterCount
        ? '${spec.slug}-ch-${clampedChapter + 1}'
        : '';

    final images = List<String>.generate(
      6,
      (index) => '${imagePrefix}page/${spec.id}/$clampedChapter/${index + 1}',
    );

    return ChapterReaderModel(
      title: '${spec.title} - Chapter $clampedChapter',
      prev: prevSlug,
      next: nextSlug,
      images: images,
    );
  }

  static String titleForId(String id) {
    return _catalog
        .firstWhere((item) => item.id == id, orElse: () => _catalog.first)
        .title;
  }

  static String originForId(String id) {
    return _catalog
        .firstWhere((item) => item.id == id, orElse: () => _catalog.first)
        .origin;
  }
}

class _PreviewComicSpec {
  final String id;
  final String title;
  final String origin;
  final String status;
  final List<String> genres;
  final String waktu;
  final int chapterCount;
  final String info;
  final String synopsis;

  const _PreviewComicSpec({
    required this.id,
    required this.title,
    required this.origin,
    required this.status,
    required this.genres,
    required this.waktu,
    required this.chapterCount,
    required this.info,
    required this.synopsis,
  });

  String get slug => '${DemoPreviewData.slugPrefix}$id';
  String get coverUrl => '${DemoPreviewData.imagePrefix}cover/$id';

  MangaModel toMangaModel(MangaSource source) {
    return MangaModel(
      title: title,
      image: coverUrl,
      chapter: 'Ch. $chapterCount',
      origin: origin,
      genre: genres.join(', '),
      waktu: waktu,
      slug: slug,
      source: source,
    );
  }
}
