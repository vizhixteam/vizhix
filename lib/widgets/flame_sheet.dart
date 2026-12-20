import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../data/wallet_repository.dart';
import '../models/story_model.dart';
import '../theme/app_colors.dart';
import '../data/local_revenue_service.dart';
import '../utils/snack.dart';

const List<int> _sendOptions = [1, 5, 10];

Future<void> showFlameSheet(BuildContext context, Story story) {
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
                SvgPicture.asset(
                  'assets/icons/flame.svg',
                  width: 26,
                  height: 26,
                ),
                const SizedBox(height: 6),
                Text(
                  'Flames: ${w.flames}  ·  Coins: ${w.coins}',
                  style: TextStyle(color: AppColors.secondaryText),
                ),
                const SizedBox(height: 16),

                // Send Flames
                const Text(
                  'Send',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final n in _sendOptions)
                      ActionChip(
                        label: Text('$n Flame${n > 1 ? 's' : ''}'),
                        onPressed: () {
                          final ok = w.sendFlames(story.id, n);
                          if (!ok) {
                            _snack(
                              context,
                              'Not enough Flames. Get more below.',
                            );
                            return;
                          }
                          _snack(
                            context,
                            'Sent $n Flame${n > 1 ? 's' : ''} to ${story.creatorName}',
                          );
                          Navigator.pop(sheetContext);
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 20),

                // Get Flames with coins
                const Text(
                  'Get Flames with coins',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () {
                    final ok = w.convertCoinsToFlames(1);
                    _snack(
                      context,
                      ok
                          ? 'Got 1 Flame for $coinsPerFlame coins'
                          : 'Not enough coins',
                    );
                  },
                  child: Text('1 Flame · $coinsPerFlame coins'),
                ),
                const SizedBox(height: 20),

                // Get Flames or coins with real money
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
                        // Later: Play Billing purchase of the 5-Flame product.
                        w.addFlames(5);
                        _snack(context, 'Added 5 Flames (test)');
                      },
                      child: const Text('5 Flames · ₹50'),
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
