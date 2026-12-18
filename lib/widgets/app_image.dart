import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Image with a loading spinner and an error box with a Retry button.
/// Works with assets now. Switch to Image.network later when pages come from the server.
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

  Widget _box(Widget child) => Container(
    width: widget.width ?? double.infinity,
    height: widget.height ?? widget.placeholderHeight,
    color: AppColors.surface,
    alignment: Alignment.center,
    child: child,
  );

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      widget.path,
      key: ValueKey(_attempt),
      width: widget.width,
      height: widget.height,
      fit: widget.fit,
      cacheWidth: widget.cacheWidth,
      frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
        if (wasSynchronouslyLoaded || frame != null) return child;
        return _box(
          const SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        );
      },
      errorBuilder: (context, error, stack) {
        if (widget.compact) {
          return _box(
            Icon(
              Icons.broken_image_outlined,
              color: AppColors.mutedText,
              size: 28,
            ),
          );
        }
        return _box(
          Column(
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
        );
      },
    );
  }
}