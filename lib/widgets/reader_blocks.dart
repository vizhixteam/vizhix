import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';

import '../models/content_block.dart';

void precacheChapterImages(BuildContext context, List<ContentBlock> blocks) {
  for (final block in blocks) {
    if (block is ImageBlock) {
      precacheImage(NetworkImage(block.url), context).catchError((_) {});
    }
  }
}

class ReaderBlocks extends StatelessWidget {
  final List<ContentBlock> blocks;
  final TextStyle textStyle;
  final double paragraphSpacing;

  const ReaderBlocks({
    super.key,
    required this.blocks,
    required this.textStyle,
    this.paragraphSpacing = 16,
  });

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[];
    for (final block in blocks) {
      if (children.isNotEmpty) {
        children.add(SizedBox(height: paragraphSpacing));
      }
      children.add(switch (block) {
        TextBlock(:final text) => Text(text, style: textStyle),
        ImageBlock(:final url) => _image(url),
      });
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
  }

  Widget _image(String url) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image.network(
        url,
        fit: BoxFit.contain,
        frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
          if (wasSynchronouslyLoaded) return child;
          return AnimatedOpacity(
            opacity: frame == null ? 0 : 1,
            duration: const Duration(milliseconds: 300),
            child: child,
          );
        },
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return const SizedBox(
            height: 240,
            child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
          );
        },
        errorBuilder: (context, error, stack) => Container(
          height: 120,
          alignment: Alignment.center,
          child: const Icon(Icons.broken_image_outlined),
        ),
      ),
    );
  }
}
