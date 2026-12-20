import 'package:flutter/material.dart';

import '../data/local_revenue_service.dart';
import '../data/unlock_repository.dart';
import '../data/wallet_repository.dart';
import '../models/story_model.dart';
import '../screens/store_screen.dart';
import '../theme/app_colors.dart';
import '../utils/snack.dart';

/// Returns true if the episode is unlocked after the sheet closes.
Future<bool> showUnlockSheet(
  BuildContext context,
  Story story,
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
        final adState = unlockRepository.adIconState(story, episode);
        final adsLeft = unlockRepository.adsLeftToday(story);
        final freeIn = unlockRepository.freeInLabel(story, episode);
        final inOrder = unlockRepository.isPrevEpisodeOpen(story, episode);

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Unlock $unit $episode',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Your coins: ${walletRepository.coins}',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.secondaryText),
                ),
                const SizedBox(height: 16),

                if (story.isOngoing && adsLeft != null) ...[
                  Text(
                    'Ads: $adsLeft of $maxOngoingAdsPerDay left today for this series',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.secondaryText,
                    ),
                  ),
                  const SizedBox(height: 8),
                ],

                if (freeIn != null) ...[
                  Text(
                    '$freeIn, or unlock now',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.secondaryText),
                  ),
                  const SizedBox(height: 8),
                ],

                // Watch an ad: only for the active episode in the ad window
                if (adState == AdState.active) ...[
                  ElevatedButton.icon(
                    onPressed: () async {
                      final watched = await showRewardedAd();
                      if (!watched) return;
                      final ok = await revenueService.unlockWithAd(
                        story: story,
                        episode: episode,
                      );
                      if (!sheetContext.mounted) return;
                      if (ok) {
                        Navigator.pop(sheetContext, true);
                      } else {
                        showAppSnack(context, 'Ad limit reached for today');
                      }
                    },
                    icon: const Icon(Icons.play_circle_outline_rounded),
                    label: Text(
                      adsLeft == null
                          ? 'Watch 1 ad'
                          : 'Watch 1 ad · $adsLeft left today',
                    ),
                  ),
                  const SizedBox(height: 10),
                ]
                // In the ad window but not active yet: explain why
                else if (adState == AdState.inactive && !inOrder) ...[
                  Text(
                    'Unlock $unit ${episode - 1} first to use ads',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.secondaryText),
                  ),
                  const SizedBox(height: 10),
                ] else if (adState == AdState.inactive && adsLeft == 0) ...[
                  Text(
                    'Ad limit reached for today',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.secondaryText),
                  ),
                  const SizedBox(height: 10),
                ],

                // Unlock with coins (no order or ad limit applies)
                ElevatedButton(
                  onPressed: () async {
                    final ok = await revenueService.unlockWithCoins(
                      story: story,
                      episode: episode,
                    );
                    if (!sheetContext.mounted) return;
                    if (ok) {
                      Navigator.pop(sheetContext, true);
                    } else {
                      showAppSnack(context, 'Not enough coins');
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
