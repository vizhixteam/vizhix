import 'package:flutter/material.dart';

import '../data/reader_font_repository.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

const Map<String, String> _previewText = {
  'Tamil': 'தமிழ் உரை',
  'Hindi': 'हिंदी पाठ',
  'Bengali': 'বাংলা পাঠ',
  'Telugu': 'తెలుగు పాఠం',
  'Kannada': 'ಕನ್ನಡ ಪಠ್ಯ',
  'Malayalam': 'മലയാളം വാചകം',
  'Arabic': 'نص عربي',
  'Japanese': '日本語の文章',
  'Korean': '한국어 문장',
  'Chinese': '中文文本',
};

/// Shows only the fonts for [language]. Used when the reader's font button is tapped.
Future<void> showReaderFontSheet(BuildContext context, String language) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.surface,
    builder: (sheetContext) => ListenableBuilder(
      listenable: readerFontRepository,
      builder: (context, _) {
        final options = AppTextStyles.readerFontsFor(language);
        final current = readerFontRepository.familyFor(language);
        final sample = _previewText[language] ?? 'The quick brown fox';

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Font · $language',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                for (final font in options)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(font.label),
                    subtitle: Text(
                      sample,
                      style: TextStyle(
                        fontFamily: font.family,
                        fontSize: 16,
                        color: AppColors.primaryText,
                      ),
                    ),
                    trailing: font.family == current
                        ? Icon(Icons.check_rounded, color: AppColors.primary)
                        : null,
                    onTap: () {
                      readerFontRepository.choose(language, font.family);
                      Navigator.pop(sheetContext);
                    },
                  ),
              ],
            ),
          ),
        );
      },
    ),
  );
}
