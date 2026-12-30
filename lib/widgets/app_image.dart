import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'shimmer.dart';

/// Image with a shimmer placeholder while loading, a fade-in when ready,
/// and an error box with a Retry button.
/// Works with bundled assets (assets/...) and web links (https://...).
class AppImage extends StatefulWidget {
  final String path;
  final double? width;
  final double? height;
  final BoxFit fit;
  final int? cacheWidth;

  /// Height of the placeholder when [height] is not given (comic pages).
  final double placeholderHeight;

  /// Small version for covers and thumbnails (icon only, no text or button).
  final bool compact;

  const AppImage({
    super.key,
    required this.path,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.cacheWidth,
    this.placeholderHeight = 420,
    this.compact = false,
  });

  @override
  State<AppImage> createState() => _AppImageState();
}

class _AppImageState extends State<AppImage> {
  int _attempt = 0;

  bool get _isNetwork => widget.path.startsWith('http');

  Widget _sized(Widget child) => SizedBox(
    width: widget.width ?? double.infinity,
    height: widget.height ?? widget.placeholderHeight,
    child: child,
  );

  Widget _frame(
    BuildContext context,
    Widget child,
    int? frame,
    bool wasSynchronouslyLoaded,
  ) {
    // Already in memory: show it straight away, no animation
    if (wasSynchronouslyLoaded) return child;

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 350),
      switchInCurve: Curves.easeOut,
      child: frame == null
          ? KeyedSubtree(
              key: const ValueKey('loading'),
              child: _sized(const Shimmer()),
            )
          : KeyedSubtree(key: const ValueKey('loaded'), child: child),
    );
  }

  Widget _error(BuildContext context, Object error, StackTrace? stack) {
    if (widget.compact) {
      return _sized(
        Container(
          color: AppColors.surface,
          alignment: Alignment.center,
          child: Icon(
            Icons.broken_image_outlined,
            color: AppColors.mutedText,
            size: 28,
          ),
        ),
      );
    }
    return _sized(
      Container(
        color: AppColors.surface,
        alignment: Alignment.center,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.broken_image_outlined,
              color: AppColors.mutedText,
              size: 32,
            ),
            const SizedBox(height: 8),
            Text(
              "Couldn't load this image",
              style: TextStyle(fontSize: 12, color: AppColors.secondaryText),
            ),
            TextButton(
              onPressed: () => setState(() => _attempt++),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isNetwork) {
      return Image.network(
        widget.path,
        key: ValueKey(_attempt),
        width: widget.width,
        height: widget.height,
        fit: widget.fit,
        cacheWidth: widget.cacheWidth,
        frameBuilder: _frame,
        errorBuilder: _error,
      );
    }
    return Image.asset(
      widget.path,
      key: ValueKey(_attempt),
      width: widget.width,
      height: widget.height,
      fit: widget.fit,
      cacheWidth: widget.cacheWidth,
      frameBuilder: _frame,
      errorBuilder: _error,
    );
  }
}
