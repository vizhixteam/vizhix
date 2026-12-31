import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:share_plus/share_plus.dart';

const _cardWidth = 360.0;
const _cardHeight = 450.0; // 4:5 ratio, exported at 3x = 1080 x 1350
const _capturePixelRatio = 3.0;
const _watermarkAsset = 'assets/watermark/novics_watermark.png';

/// Builds the quote card off-screen, turns it into a PNG and opens the share sheet.
/// Returns false if the card could not be drawn.
Future<bool> shareQuoteCard(BuildContext context, QuoteCard card) async {
  final overlay = Overlay.of(context, rootOverlay: true);
  try {
    await precacheImage(const AssetImage(_watermarkAsset), context);
  } catch (_) {}

  final key = GlobalKey();
  final entry = OverlayEntry(
    builder: (_) => Positioned(
      left: -10000, // drawn off-screen, never visible to the reader
      top: 0,
      child: Material(
        type: MaterialType.transparency,
        child: RepaintBoundary(key: key, child: card),
      ),
    ),
  );
  overlay.insert(entry);

  Uint8List? bytes;
  try {
    await WidgetsBinding.instance.endOfFrame;
    await WidgetsBinding
        .instance
        .endOfFrame; // second frame so the watermark paints
    final boundary =
        key.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) return false;
    final image = await boundary.toImage(pixelRatio: _capturePixelRatio);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    bytes = data?.buffer.asUint8List();
  } finally {
    entry.remove();
  }

  if (bytes == null) return false;

  await SharePlus.instance.share(
    ShareParams(
      files: [
        XFile.fromData(bytes, mimeType: 'image/png', name: 'novics_quote.png'),
      ],
    ),
  );
  return true;
}

/// The quote card itself. Uses the reader's current theme colors and font.
class QuoteCard extends StatelessWidget {
  const QuoteCard({
    super.key,
    required this.quote,
    required this.storyTitle,
    required this.chapterLabel,
    required this.background,
    required this.ink,
    this.fontFamily,
  });

  final String quote;
  final String storyTitle;
  final String chapterLabel;
  final Color background;
  final Color ink;
  final String? fontFamily;

  @override
  Widget build(BuildContext context) {
    final muted = ink.withValues(alpha: 0.6);

    return SizedBox(
      width: _cardWidth,
      height: _cardHeight,
      child: ColoredBox(
        color: background,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 24, 28, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '\u201C',
                style: TextStyle(
                  fontFamily: fontFamily,
                  fontFamilyFallback: const ['NotoSerifTamil'],
                  fontSize: 56,
                  height: 0.9,
                  color: ink.withValues(alpha: 0.35),
                ),
              ),
              Expanded(
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: SizedBox(
                      width: _cardWidth - 56,
                      child: Text(
                        quote,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: fontFamily,
                          fontFamilyFallback: const ['NotoSerifTamil'],
                          fontSize: 22,
                          height: 1.5,
                          color: ink,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Text(
                storyTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: ink,
                ),
              ),
              const SizedBox(height: 2),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      chapterLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: muted),
                    ),
                  ),
                  _Watermark(color: ink),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Watermark extends StatelessWidget {
  const _Watermark({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return ColorFiltered(
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
      child: Image.asset(_watermarkAsset, width: 80, fit: BoxFit.contain),
    );
  }
}
