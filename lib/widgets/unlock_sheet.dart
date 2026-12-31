import 'package:flutter/material.dart';

import '../data/local_revenue_service.dart';
import '../data/unlock_repository.dart';
import '../data/wallet_repository.dart';
import '../models/story_model.dart';
import '../screens/store_screen.dart';
import '../theme/app_colors.dart';
import '../utils/count_format.dart';
import '../utils/snack.dart';
import '../utils/require_sign_in.dart';

/// Returns true if the episode is unlocked after the sheet closes.
Future<bool> showUnlockSheet(
  BuildContext context,
  Story story,
  String language,
  int episode,
) async {
  final navigator = Navigator.of(context); // used for "Get more coins"
  final unit = story.isComic ? 'Episode' : 'Chapter';

  final unlocked = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: AppColors.surface,
    builder: (sheetContext) => ListenableBuilder(
      listenable: Listenable.merge([walletRepository, unlockRepository]),
      builder: (context, _) {
        final price = unlockRepository.coinPrice(story);
        final adActive =
            unlockRepository.adIconState(story, language, episode) ==
            AdState.active;
        final freeIn = unlockRepository.freeInLabel(story, language, episode);

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Unlock $unit $episode · $language',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Your coins: ${formatCount(walletRepository.coins)}',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.secondaryText),
                ),
                const SizedBox(height: 16),

                if (freeIn != null) ...[
                  Text(
                    '$freeIn, or unlock now',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.secondaryText),
                  ),
                  const SizedBox(height: 8),
                ],

                // One rewarded ad unlocks this episode
                if (adActive) ...[
                  ElevatedButton.icon(
                    onPressed: () async {
                      if (!await requireSignIn(
                        context,
                        reason: 'to watch ads',
                      )) {
                        return;
                      }
                      if (!context.mounted) return;
                      final ok = await revenueService.unlockWithAd(
                        story: story,
                        language: language,
                        episode: episode,
                      );
                      if (!sheetContext.mounted) return;
                      if (ok) {
                        Navigator.pop(sheetContext, true);
                      } else {
                        showAppSnack(
                          context,
                          unlockRepository.lastError ??
                              'This episode cannot be unlocked right now',
                        );
                      }
                    },
                    icon: const Icon(Icons.play_circle_outline_rounded),
                    label: const Text('Watch 1 ad'),
                  ),
                  const SizedBox(height: 10),
                ],

                // Coins
                ElevatedButton(
                  onPressed: () async {
                    if (!await requireSignIn(
                      sheetContext,
                      reason: 'to use coins',
                    )) {
                      return;
                    }
                    if (!sheetContext.mounted) return;
                    final ok = await revenueService.unlockWithCoins(
                      story: story,
                      language: language,
                      episode: episode,
                    );
                    if (!sheetContext.mounted) return;
                    if (ok) {
                      Navigator.pop(sheetContext, true);
                    } else {
                      showAppSnack(
                        context,
                        unlockRepository.lastError ?? 'Not enough coins',
                      );
                    }
                  },
                  child: Text('Unlock with $price coins'),
                ),
                const SizedBox(height: 6),
                TextButton(
                  onPressed: () {
                    Navigator.pop(sheetContext, false);
                    navigator.push(
                      MaterialPageRoute(builder: (_) => const StoreScreen()),
                    );
                  },
                  child: const Text('Get more coins'),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );

  return unlocked == true;
}

/// Test stub: pretends an ad finished. Replace with a real AdMob rewarded ad later.
Future<bool> showRewardedAd() async {
  await Future.delayed(const Duration(seconds: 1));
  return true;
}
