import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class AdService {
  AdService._();
  static final AdService instance = AdService._();

  // Tes IDs réels AdMob
  static const String bannerUnitId =
      'ca-app-pub-7735874934901711/4923446463';
  static const String interstitialUnitId =
      'ca-app-pub-7735874934901711/2947397697';
  static const String appOpenUnitId =
      'ca-app-pub-7735874934901711/1287453780';

  bool _initialized = false;

  // --- Interstitial ---
  InterstitialAd? _interstitialAd;
  bool _isLoadingInterstitial = false;
  DateTime? _lastInterstitialShownAt;
  int _actionsCount = 0;

  static const Duration _interstitialCooldown = Duration(minutes: 3);
  static const int _minActionsBeforeFirstInterstitial = 3;

  // --- App Open ---
  AppOpenAd? _appOpenAd;
  bool _isLoadingAppOpen = false;
  bool _isShowingAppOpen = false;
  DateTime? _lastAppOpenShownAt;
  DateTime? _appOpenLoadTime;
  DateTime? _pausedAt;

  static const Duration _minBackgroundDuration = Duration(seconds: 30);
  static const Duration _appOpenCooldown = Duration(hours: 4);

  Future<void> init() async {
    if (_initialized) return;
    await MobileAds.instance.initialize();
    _initialized = true;
    loadInterstitial();
    loadAppOpenAd();
  }

  // -------------------- INTERSTITIAL --------------------

  void loadInterstitial() {
    if (_isLoadingInterstitial || _interstitialAd != null) return;
    _isLoadingInterstitial = true;

    InterstitialAd.load(
      adUnitId: interstitialUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialAd = ad;
          _isLoadingInterstitial = false;
        },
        onAdFailedToLoad: (error) {
          debugPrint('AdService: Interstitial failed to load: $error');
          _interstitialAd = null;
          _isLoadingInterstitial = false;
        },
      ),
    );
  }

  /// À appeler APRÈS une action utilisateur terminée (ex: ajout d'une transaction).
  void maybeShowInterstitialAfterAction({bool skip = false}) {
    if (skip) return;
    _actionsCount++;

    if (_actionsCount < _minActionsBeforeFirstInterstitial) return;
    if (_interstitialAd == null) {
      loadInterstitial();
      return;
    }

    final now = DateTime.now();
    if (_lastInterstitialShownAt != null &&
        now.difference(_lastInterstitialShownAt!) < _interstitialCooldown) {
      return;
    }

    final ad = _interstitialAd!;
    _interstitialAd = null;

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        loadInterstitial();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        debugPrint('AdService: Interstitial failed to show: $error');
        ad.dispose();
        loadInterstitial();
      },
    );

    _lastInterstitialShownAt = now;
    ad.show();
  }

  // -------------------- APP OPEN --------------------

  void loadAppOpenAd() {
    if (_isLoadingAppOpen || _appOpenAd != null) return;
    _isLoadingAppOpen = true;

    AppOpenAd.load(
      adUnitId: appOpenUnitId,
      request: const AdRequest(),
      adLoadCallback: AppOpenAdLoadCallback(
        onAdLoaded: (ad) {
          _appOpenAd = ad;
          _appOpenLoadTime = DateTime.now();
          _isLoadingAppOpen = false;
        },
        onAdFailedToLoad: (error) {
          debugPrint('AdService: AppOpen failed to load: $error');
          _appOpenAd = null;
          _isLoadingAppOpen = false;
        },
      ),
    );
  }

  bool get _isAppOpenAdAvailable {
    if (_appOpenAd == null || _appOpenLoadTime == null) return false;
    // Les App Open ads expirent après 4 heures
    return DateTime.now().difference(_appOpenLoadTime!) <
        const Duration(hours: 4);
  }

  void onAppPaused() {
    _pausedAt = DateTime.now();
  }

  /// À appeler quand l'app revient au premier plan (et que l'onboarding est terminé).
  void onAppResumed({required bool onboardingDone}) {
    if (!onboardingDone) return;
    if (_isShowingAppOpen) return;

    final now = DateTime.now();
    if (_pausedAt == null ||
        now.difference(_pausedAt!) < _minBackgroundDuration) {
      return;
    }

    if (_lastAppOpenShownAt != null &&
        now.difference(_lastAppOpenShownAt!) < _appOpenCooldown) {
      return;
    }

    if (!_isAppOpenAdAvailable) {
      _appOpenAd?.dispose();
      _appOpenAd = null;
      loadAppOpenAd();
      return;
    }

    final ad = _appOpenAd!;
    _appOpenAd = null;
    _isShowingAppOpen = true;

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        _isShowingAppOpen = false;
        ad.dispose();
        loadAppOpenAd();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        debugPrint('AdService: AppOpen failed to show: $error');
        _isShowingAppOpen = false;
        ad.dispose();
        loadAppOpenAd();
      },
    );

    _lastAppOpenShownAt = now;
    ad.show();
  }
}