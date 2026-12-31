import 'package:flutter/material.dart';

import '../models/content_block.dart';

const _imageRadius = BorderRadius.all(Radius.circular(12));
const _imageFadeDuration = Duration(milliseconds: 300);
const _imageLoadingHeight = 240.0;
const _imageErrorHeight = 120.0;

/// Starts loading every image in [blocks] so they appear without a delay.
void precacheChapterImages(BuildContext context, List<ContentBlock> blocks) {
  for (final block in blocks) {
    if (block is ImageBlock) {
      precacheImage(NetworkImage(block.url), context).catchError((_) {});
    }
  }
}

/// Renders a chapter's text and image blocks in order.
class ReaderBlocks extends StatelessWidget {
  const ReaderBlocks({
    super.key,
    required this.blocks,
    required this.textStyle,
    this.paragraphSpacing = 16,
    this.onShareQuote,
  });

  final List<ContentBlock> blocks;
  final TextStyle textStyle;
  final double paragraphSpacing;

  /// Called with the selected text when a reader taps "Share quote".
  final ValueChanged<String>? onShareQuote;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < blocks.length; i++) ...[
          if (i > 0) SizedBox(height: paragraphSpacing),
          _buildBlock(blocks[i]),
        ],
      ],
    );
  }

  Widget _buildBlock(ContentBlock block) {
    return switch (block) {
      TextBlock(:final text) => _QuotableText(
        text: text,
        style: textStyle,
        onShareQuote: onShareQuote,
      ),
      ImageBlock(:final url) => _ReaderImage(url: url),
    };
  }
}

/// A paragraph the reader can select. The selection menu offers only
/// "Share quote", so the text never reaches the clipboard.
class _QuotableText extends StatelessWidget {
  const _QuotableText({
    required this.text,
    required this.style,
    this.onShareQuote,
  });

  final String text;
  final TextStyle style;
  final ValueChanged<String>? onShareQuote;

  @override
  Widget build(BuildContext context) {
    return SelectableText(
      text,
      style: style,
      contextMenuBuilder: (context, editableTextState) {
        final value = editableTextState.textEditingValue;
        final selection = value.selection;
        final quote = selection.isValid && !selection.isCollapsed
            ? selection.textInside(value.text).trim()
            : '';

        return AdaptiveTextSelectionToolbar.buttonItems(
          anchors: editableTextState.contextMenuAnchors,
          buttonItems: [
            ContextMenuButtonItem(
              type: ContextMenuButtonType.custom,
              label: 'Share quote',
              onPressed: () {
                editableTextState.hideToolbar();
                if (quote.isNotEmpty) onShareQuote?.call(quote);
              },
            ),
          ],
        );
      },
    );
  }
}

class _ReaderImage extends StatelessWidget {
  const _ReaderImage({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: _imageRadius,
      child: Image.network(
        url,
        fit: BoxFit.contain,
        frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
          if (wasSynchronouslyLoaded) return child;
          return AnimatedOpacity(
            opacity: frame == null ? 0 : 1,
            duration: _imageFadeDuration,
            child: child,
          );
        },
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return const SizedBox(
            height: _imageLoadingHeight,
            child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
          );
        },
        errorBuilder: (context, error, stack) => const SizedBox(
          height: _imageErrorHeight,
          child: Center(child: Icon(Icons.broken_image_outlined)),
        ),
      ),
    );
  }
}
