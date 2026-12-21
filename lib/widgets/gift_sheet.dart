import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../data/wallet_repository.dart';
import '../models/story_model.dart';
import '../theme/app_colors.dart';
import '../utils/count_format.dart';
import '../utils/snack.dart';

const List<int> _giftOptions = [1, 5, 10];

Future<void> showGiftSheet(BuildContext context, Story story) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.surface,
    isScrollControlled: true,
    builder: (sheetContext) => ListenableBuilder(
      listenable: walletRepository,
      builder: (context, _) {
        final w = walletRepository;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    SvgPicture.asset(
                      'assets/icons/gift.svg',
                      width: 26,
                      height: 26,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Send a Gift to ${story.creatorName}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Gifts: ${formatCount(w.gifts)}  ·  Coins: ${formatCount(w.coins)}',
                  style: TextStyle(color: AppColors.secondaryText),
                ),
                const SizedBox(height: 16),

                // Send Gifts
                const Text(
                  'Send',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final n in _giftOptions)
                      ActionChip(
                        label: Text('$n Gift${n > 1 ? 's' : ''}'),
                        onPressed: () {
                          final ok = w.sendGifts(story.id, n);
                          if (!ok) {
                            _snack(
                              context,
                              'Not enough Gifts. Get more below.',
                            );
                            return;
                          }
                          _snack(
                            context,
                            'Sent $n Gift${n > 1 ? 's' : ''} to ${story.creatorName}',
                          );
                          Navigator.pop(sheetContext);
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 20),

                // Get Gifts with coins
                const Text(
                  'Get Gifts with coins',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () {
                    final ok = w.convertCoinsToGifts(1);
                    _snack(
                      context,
                      ok
                          ? 'Got 1 Gift for $coinsPerGift coins'
                          : 'Not enough coins',
                    );
                  },
                  child: Text('1 Gift · $coinsPerGift coins'),
                ),
                const SizedBox(height: 20),

                // Get Gifts or coins with real money
                const Text(
                  'Buy with money',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    OutlinedButton(
                      onPressed: () {
                        // Later: Play Billing purchase of the 5-Gift product.
                        w.addGifts(5);
                        _snack(context, 'Added 5 Gifts (test)');
                      },
                      child: const Text('5 Gifts · ₹50'),
                    ),
                    OutlinedButton(
                      onPressed: () {
                        // Later: Play Billing purchase of the 100-coin product.
                        w.addCoins(100);
                        _snack(context, 'Added 100 coins (test)');
                      },
                      child: const Text('100 coins · ₹100'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

void _snack(BuildContext context, String message) {
  showAppSnack(context, message);
}
