import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:startapp_sdk/startapp.dart';
import 'profile_service.dart';

class StartAppAdService {
  static final StartAppAdService instance = StartAppAdService._();

  static const String appId = '208326493';
  static const int _chapterInterval = 3;
  static const String _chapterCounterKey = 'startapp_chapter_open_count';

  final StartAppSdk _sdk = StartAppSdk();
  StartAppRewardedVideoAd? _rewardedVideoAd;
  bool _isLoading = false;
  bool _isInitialized = false;

  VoidCallback? _currentRewardCallback;
  VoidCallback? _currentClosedCallback;

  StartAppAdService._();

  bool get isAdLoaded => _rewardedVideoAd != null;

  Future<void> init({bool testMode = false}) async {
    if (_isInitialized) return;
    _isInitialized = true;

    if (testMode || kDebugMode) {
      try {
        await _sdk.setTestAdsEnabled(true);
      } catch (e) {
        debugPrint('[StartApp] Gagal set test ads: $e');
      }
    }

    loadRewardedVideoAd();
  }

  void loadRewardedVideoAd() {
    if (_isLoading || _rewardedVideoAd != null) return;
    _isLoading = true;

    try {
      _sdk
          .loadRewardedVideoAd(
            onAdDisplayed: () {
              debugPrint('[StartApp] Rewarded Video Ad ditampilkan.');
            },
            onAdNotDisplayed: () {
              debugPrint('[StartApp] Rewarded Video Ad gagal ditampilkan.');
              _rewardedVideoAd?.dispose();
              _rewardedVideoAd = null;
              _isLoading = false;
              _scheduleNextLoad();
            },
            onAdHidden: () {
              debugPrint('[StartApp] Rewarded Video Ad ditutup.');
              _rewardedVideoAd?.dispose();
              _rewardedVideoAd = null;
              _currentClosedCallback?.call();
              _currentClosedCallback = null;
              // Langsung muat iklan berikutnya untuk sesi selanjutnya
              loadRewardedVideoAd();
            },
            onVideoCompleted: () {
              debugPrint('[StartApp] Video selesai ditonton. Berikan reward.');
              _currentRewardCallback?.call();
              _currentRewardCallback = null;
            },
          )
          .then((ad) {
            debugPrint('[StartApp] Rewarded Video Ad berhasil dimuat.');
            _rewardedVideoAd = ad;
            _isLoading = false;
          })
          .catchError((error) {
            debugPrint('[StartApp] Gagal memuat Rewarded Video Ad: $error');
            _rewardedVideoAd = null;
            _isLoading = false;
            _scheduleNextLoad();
          });
    } catch (e) {
      debugPrint('[StartApp] Error memanggil loadRewardedVideoAd: $e');
      _isLoading = false;
    }
  }

  void _scheduleNextLoad() {
    Future.delayed(const Duration(seconds: 30), () {
      loadRewardedVideoAd();
    });
  }

  /// Menampilkan Rewarded Video Ad jika sudah siap.
  /// [onReward] dipanggil saat video selesai ditonton.
  /// [onClosed] dipanggil saat iklan ditutup.
  /// Mengembalikan true jika berhasil dipanggil.
  bool showRewardedVideo({
    VoidCallback? onReward,
    VoidCallback? onClosed,
  }) {
    if (_rewardedVideoAd == null) {
      debugPrint('[StartApp] Rewarded ad belum siap.');
      loadRewardedVideoAd();
      return false;
    }

    _currentRewardCallback = onReward;
    _currentClosedCallback = onClosed;

    try {
      _rewardedVideoAd!.show();
      return true;
    } catch (e) {
      debugPrint('[StartApp] Gagal memanggil show(): $e');
      _rewardedVideoAd?.dispose();
      _rewardedVideoAd = null;
      loadRewardedVideoAd();
      return false;
    }
  }

  /// Pencatat pembacaan chapter.
  /// Menampilkan Rewarded Video Ad setiap interval tertentu (default tiap 3 chapter).
  Future<void> recordChapterOpened({
    VoidCallback? onReward,
    VoidCallback? onClosed,
  }) async {
    try {
      if ((await const ProfileService().getCurrentProfile())?.isPremium == true) return;
    } catch (_) { /* Reading remains available when profile lookup fails. */ }
    final prefs = await SharedPreferences.getInstance();
    final nextCount = (prefs.getInt(_chapterCounterKey) ?? 0) + 1;
    await prefs.setInt(_chapterCounterKey, nextCount);

    if (nextCount % _chapterInterval != 0) return;

    if (isAdLoaded) {
      showRewardedVideo(onReward: onReward, onClosed: onClosed);
    } else {
      loadRewardedVideoAd();
    }
  }
}
