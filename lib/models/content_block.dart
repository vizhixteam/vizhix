/// One piece of a novel chapter: a paragraph of text or an image.
sealed class ContentBlock {
  const ContentBlock();
}

class TextBlock extends ContentBlock {
  final String text;
  const TextBlock(this.text);
}

class ImageBlock extends ContentBlock {
  final String url;
  const ImageBlock(this.url);
}

/// Creators can place at most this many images in one novel chapter.
const int kMaxImagesPerChapter = 2;

/// Keeps the app within the rule, even if extra images get through.
List<ContentBlock> limitImages(List<ContentBlock> blocks) {
  final result = <ContentBlock>[];
  var images = 0;
  for (final block in blocks) {
    if (block is ImageBlock) {
      if (images >= kMaxImagesPerChapter) continue;
      images++;
    }
    result.add(block);
  }
  return result;
}
