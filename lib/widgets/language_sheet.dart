import 'package:flutter/material.dart';

import '../data/language_repository.dart';
import '../models/story_model.dart';
import '../theme/app_colors.dart';
import '../utils/language_label.dart';

/// Lists the languages a series was uploaded in. The chosen one is checked.
Future<void> showLanguageSheet(BuildContext context, Story story) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.surface,
    builder: (sheetContext) => ListenableBuilder(
      listenable: languageRepository,
      builder: (context, _) {
        final current = languageRepository.selectedFor(story);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Language',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                for (final lang in story.languages)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Container(
                      width: 28,
                      height: 28,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.primary),
                      ),
                      child: Text(
                        languageLabel(lang),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    title: Text(lang),
                    subtitle: Text(
                      '${story.chaptersFor(lang)} chapters',
                      style: TextStyle(color: AppColors.secondaryText),
                    ),
                    trailing: lang == current
                        ? Icon(Icons.check_rounded, color: AppColors.primary)
                        : null,
                    onTap: () {
                      languageRepository.choose(story, lang);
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
