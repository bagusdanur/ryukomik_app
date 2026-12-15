import 'package:flutter/material.dart';

import '../constants/app_sizes.dart';
import '../services/demo_preview_data.dart';
import '../theme/app_colors.dart';

class PreviewArtwork extends StatelessWidget {
  final String uri;
  final double? width;
  final double? height;
  final bool isReaderPage;

  const PreviewArtwork({
    super.key,
    required this.uri,
    this.width,
    this.height,
    this.isReaderPage = false,
  });

  @override
  Widget build(BuildContext context) {
    final parsed = Uri.tryParse(uri);
    final host = parsed?.host ?? 'cover';
    final segments = parsed?.pathSegments ?? const <String>[];

    if (isReaderPage || host == 'page') {
      final comicId = segments.isNotEmpty ? segments[0] : 'pedang-bayangan';
      final chapter = segments.length > 1 ? segments[1] : '1';
      final page = segments.length > 2 ? segments[2] : '1';
      return _ReaderPreviewPage(
        comicId: comicId,
        chapter: chapter,
        page: page,
      );
    }

    final comicId = segments.isNotEmpty ? segments[0] : 'pedang-bayangan';
    return _CoverPreviewArt(
      comicId: comicId,
      width: width,
      height: height,
    );
  }
}

class _CoverPreviewArt extends StatelessWidget {
  final String comicId;
  final double? width;
  final double? height;

  const _CoverPreviewArt({
    required this.comicId,
    this.width,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    final palette = _paletteFor(comicId);
    final title = DemoPreviewData.titleForId(comicId);
    final origin = DemoPreviewData.originForId(comicId);

    return Container(
      width: width,
      height: height,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [palette.$1, palette.$2, AppColors.background],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: -30,
            right: -25,
            child: Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    palette.$3.withValues(alpha: 0.42),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -40,
            left: -30,
            child: Container(
              width: 160,
              height: 160,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.primary.withValues(alpha: 0.25),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Center(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.readerBlack.withValues(alpha: 0.45),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: palette.$3.withValues(alpha: 0.65),
                      ),
                    ),
                    child: Icon(
                      _iconFor(comicId),
                      color: AppColors.textPrimary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    origin.toUpperCase(),
                    style: TextStyle(
                      color: palette.$3,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.4,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReaderPreviewPage extends StatelessWidget {
  final String comicId;
  final String chapter;
  final String page;

  const _ReaderPreviewPage({
    required this.comicId,
    required this.chapter,
    required this.page,
  });

  @override
  Widget build(BuildContext context) {
    final palette = _paletteFor(comicId);
    final title = DemoPreviewData.titleForId(comicId);
    final pageNum = int.tryParse(page) ?? 1;
    final scenes = _storyScenes(title, chapter);
    final scene = scenes[(pageNum - 1) % scenes.length];

    return Container(
      width: double.infinity,
      color: AppColors.readerBlack,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 14),
      child: Container(
        height: 580,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              palette.$1.withValues(alpha: 0.85),
              AppColors.surface,
              AppColors.background,
            ],
          ),
          borderRadius: BorderRadius.circular(AppSizes.radiusM),
          border: Border.all(color: AppColors.borderStrong, width: 1.4),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(AppSizes.radiusPill),
                  ),
                  child: Text(
                    'PREVIEW CH. $chapter',
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  'HALAMAN 0$pageNum / 06',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              flex: 5,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      palette.$2.withValues(alpha: 0.9),
                      AppColors.readerBlack.withValues(alpha: 0.92),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(AppSizes.radiusM),
                  border: Border.all(
                    color: palette.$3.withValues(alpha: 0.45),
                    width: 1.5,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      _iconFor(comicId),
                      color: palette.$3,
                      size: 46,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      scene.$1,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.2,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      scene.$2,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13.5,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Expanded(
              flex: 3,
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceAlt,
                        borderRadius: BorderRadius.circular(AppSizes.radiusM),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.textPrimary,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text(
                              scene.$3,
                              style: const TextStyle(
                                color: AppColors.readerBlack,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                height: 1.3,
                              ),
                            ),
                          ),
                          const Spacer(),
                          Text(
                            'Ketuk tengah layar untuk buka/tutup kontrol reader.',
                            style: TextStyle(
                              color: AppColors.textMuted.withValues(alpha: 0.9),
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

(Color, Color, Color) _paletteFor(String id) {
  return switch (id) {
    'pedang-bayangan' => (
      const Color(0xFF3E1420),
      const Color(0xFF1A101B),
      const Color(0xFFE93B4F),
    ),
    'akademi-naga-merah' => (
      const Color(0xFF421E12),
      const Color(0xFF1A1318),
      const Color(0xFFFF7A45),
    ),
    'kronik-kaisar-langit' => (
      const Color(0xFF14283E),
      const Color(0xFF101522),
      const Color(0xFF56A8FF),
    ),
    'pemburu-gerbang-s' => (
      const Color(0xFF281845),
      const Color(0xFF121022),
      const Color(0xFFA77BFF),
    ),
    'pendekar-senja' => (
      const Color(0xFF352814),
      const Color(0xFF171514),
      const Color(0xFFF5C451),
    ),
    _ => (
      const Color(0xFF13332B),
      const Color(0xFF10191A),
      const Color(0xFF3FD07A),
    ),
  };
}

IconData _iconFor(String id) {
  return switch (id) {
    'pedang-bayangan' => Icons.bolt_rounded,
    'akademi-naga-merah' => Icons.local_fire_department_rounded,
    'kronik-kaisar-langit' => Icons.auto_awesome_rounded,
    'pemburu-gerbang-s' => Icons.shield_moon_rounded,
    'pendekar-senja' => Icons.nights_stay_rounded,
    _ => Icons.castle_rounded,
  };
}

List<(String, String, String)> _storyScenes(String title, String chapter) {
  return [
    (
      'ADEGAN PEMBUKA · CH. $chapter',
      '$title dimulai di bawah langit malam yang retak oleh kilatan energi misterius.',
      '"Akhirnya gerbang itu terbuka juga..."',
    ),
    (
      'PERTEMUAN TAK TERDUGA',
      'Sosok berjubah gelap muncul di ujung jembatan batu, mengamati setiap langkah.',
      '"Kau masih ingat janji kita sepuluh tahun lalu?"',
    ),
    (
      'TEKNIK RAHASIA BANGKIT',
      'Aura merah menyala di sekeliling arena, menggetarkan seluruh pilar menara.',
      '"Kali ini aku tidak akan kalah lagi!"',
    ),
    (
      'BENTROKAN PUNCAK',
      'Dua kekuatan besar bertabrakan dalam sekejap — menguji smooth scroll & kontrol reader.',
      '"Tahan! Jangan sampai segelnya hancur!"',
    ),
    (
      'RAHASIA TERUNGKAP',
      'Di balik debu pertarungan, sebuah simbol kuno menyala di atas lantai batu.',
      '"Jadi selama ini dialah dalang sebenarnya..."',
    ),
    (
      'BERSAMBUNG KE CHAPTER BERIKUTNYA',
      'Kamu bisa coba tombol Chapter Selanjutnya / Sebelumnya di bar bawah reader.',
      '"Perjalanan yang sebenarnya baru saja dimulai."',
    ),
  ];
}
