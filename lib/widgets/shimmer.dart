import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Grey block with a soft light band sweeping across it.
class Shimmer extends StatefulWidget {
  final Color? base;
  final Color? highlight;

  const Shimmer({super.key, this.base, this.highlight});

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = widget.base ?? AppColors.surface;
    final highlight = widget.highlight ?? AppColors.elevatedSurface;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value * 2 - 1; // moves from -1 to 1
        return DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment(-1 + t, 0),
              end: Alignment(1 + t, 0),
              colors: [base, highlight, base],
              stops: const [0.25, 0.5, 0.75],
            ),
          ),
        );
      },
    );
  }
}

/// Grey shimmering lines shaped like a paragraph of text.
class TextSkeleton extends StatelessWidget {
  final Color? base;
  final Color? highlight;

  const TextSkeleton({super.key, this.base, this.highlight});

  // Line widths as a fraction of the width. 0 means a gap between paragraphs.
  static const _pattern = [
    1.0,
    0.96,
    0.88,
    0.62,
    0.0,
    0.98,
    0.93,
    0.85,
    0.9,
    0.55,
    0.0,
    0.97,
    0.8,
    0.0,
  ];

  @override
  Widget build(BuildContext context) {
    final fullPagePattern = [..._pattern, ..._pattern, ..._pattern];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final w in fullPagePattern)
          if (w == 0)
            const SizedBox(height: 18)
          else
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: FractionallySizedBox(
                widthFactor: w,
                alignment: Alignment.centerLeft,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: SizedBox(
                    height: 14,
                    child: Shimmer(base: base, highlight: highlight),
                  ),
                ),
              ),
            ),
      ],
    );
  }
}
