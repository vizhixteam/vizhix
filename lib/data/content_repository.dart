import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/content_block.dart';
import '../models/story_model.dart';

class EpisodeContent {
  final List<ContentBlock> blocks; // novel text and images, in reading order
  final List<String> pages; // comic page images, in order

  const EpisodeContent({this.blocks = const [], this.pages = const []});

  /// Text paragraphs only, for code that still reads paragraphs.
  List<String> get paragraphs => [
    for (final block in blocks)
      if (block is TextBlock) block.text,
  ];
}

/// Loads one episode's content from Supabase.
/// Comics: image blocks become pages. Novels: text and image blocks in order.
Future<EpisodeContent> contentFor(
  Story story,
  String language,
  int episode,
) async {
  final rows = List<Map<String, dynamic>>.from(
    await Supabase.instance.client
        .from('episode_blocks')
        .select('kind, text_body, image_url')
        .eq('series_id', story.id)
        .eq('language', language)
        .eq('episode_number', episode)
        .order('position'),
  );

  if (story.isComic) {
    return EpisodeContent(
      pages: [
        for (final r in rows)
          if (r['kind'] == 'image') r['image_url'] as String,
      ],
    );
  }

  final blocks = <ContentBlock>[
    for (final r in rows)
      if (r['kind'] == 'text')
        TextBlock(r['text_body'] as String)
      else
        ImageBlock(r['image_url'] as String),
  ];

  if (blocks.isEmpty) {
    return EpisodeContent(
      blocks: [TextBlock('This episode has no text in $language yet.')],
    );
  }

  return EpisodeContent(blocks: limitImages(blocks));
}
