import '../models/story_model.dart';

const String _sampleEnglishText =
    'The wind carried the scent of rain across the quiet valley as the gates of the ancient archive finally swung open. For generations, storytellers had whispered of worlds bound between ink and imagination, waiting for someone bold enough to turn the first page.\n\n'
    'Every step inside echoed softly against towering stone pillars carved with forgotten emblems. In the center of the hall rested a single glowing manuscript, its pages shifting gently as if breathing on their own.\n\n'
    'Outside, distant thunder rolled over the ridge, illuminating the stained-glass dome in flashes of violet and gold. Whatever awaited beyond the threshold would change everything they thought they knew.\n\n'
    'Whether this journey would end in triumph or peril remained unwritten—but there was no turning back now.';

class EpisodeContent {
  final List<String> paragraphs; // novel text
  final List<String> pages; // comic page images

  const EpisodeContent({required this.paragraphs, required this.pages});
}

/// Sample content for now. Replace the body with a server request later.
EpisodeContent contentFor(Story story, String language, int episode) {
  if (story.isComic) {
    return EpisodeContent(
      paragraphs: const [],
      pages: [story.coverPath, story.coverPath, story.coverPath],
    );
  }

  if (language == 'English') {
    return EpisodeContent(
      paragraphs: _sampleEnglishText.split('\n\n'),
      pages: const [],
    );
  }

  // Other languages show a clear placeholder, so the switch is visible.
  return EpisodeContent(
    paragraphs: [
      '$language edition, episode $episode.',
      'The translated text for this episode comes from the server. '
          'Until then, this placeholder shows which language was chosen.',
    ],
    pages: const [],
  );
}
