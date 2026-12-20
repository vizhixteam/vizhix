import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class NovicsBannerAd extends StatefulWidget {
  final String adUnitId;

  /// Pass AdSize.mediumRectangle (300x250) for between-chapter ads.
  /// Leave null for an adaptive banner that fits the screen width (Home).
  final AdSize? fixedSize;

  final VoidCallback? onImpression;

  const NovicsBannerAd({
    super.key,
    required this.adUnitId,
    this.fixedSize,
    this.onImpression,
  });

  @override
  State<NovicsBannerAd> createState() => _NovicsBannerAdState();
}

class _NovicsBannerAdState extends State<NovicsBannerAd> {
  BannerAd? _bannerAd;
  bool _isLoaded = false;
  bool _hasFailed = false;
  bool _isRequesting = false;
  int _retryCount = 0;
  static const int _maxRetries = 3;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_bannerAd == null && !_hasFailed && !_isRequesting) {
      _loadAd();
    }
  }

  Future<void> _loadAd() async {
    _isRequesting = true;

    final double screenWidth = MediaQuery.of(context).size.width;

    final AdSize? adaptive = widget.fixedSize == null
        ? AdSize.getCurrentOrientationInlineAdaptiveBannerAdSize(
            screenWidth.truncate() - 32, // 16px margin on each side
          )
        : null;

    if (!mounted) return;

    final AdSize size = widget.fixedSize ?? adaptive ?? AdSize.banner;

    final banner = BannerAd(
      adUnitId: widget.adUnitId,
      size: size,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          if (!mounted) {
            ad.dispose();
            return;
          }
          setState(() {
            _bannerAd = ad as BannerAd;
            _isLoaded = true;
          });
        },
        onAdImpression: (ad) => widget.onImpression?.call(),
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
          if (!mounted) return;

          if (_retryCount < _maxRetries) {
            _retryCount++;
            _isRequesting = false;
            Future.delayed(const Duration(seconds: 10), () {
              if (mounted && _bannerAd == null) _loadAd();
            });
          } else {
            setState(() => _hasFailed = true);
          }
        },
      ),
    );

    await banner.load();
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Show nothing until an ad has loaded, so there's no trace when it fails
    if (!_isLoaded || _bannerAd == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Ad',
            style: TextStyle(
              fontSize: 10,
              color: Colors.grey.shade500,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 4),
          SizedBox(
            width: _bannerAd!.size.width.toDouble(),
            height: _bannerAd!.size.height.toDouble(),
            child: AdWidget(ad: _bannerAd!),
          ),
        ],
      ),
    );
  }
}

class KeepAliveBannerAd extends StatefulWidget {
  final Widget adChild;
  const KeepAliveBannerAd({super.key, required this.adChild});

  @override
  State<KeepAliveBannerAd> createState() => _KeepAliveBannerAdState();
}

class _KeepAliveBannerAdState extends State<KeepAliveBannerAd>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.adChild;
  }
}
