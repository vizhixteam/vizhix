import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../data/local_revenue_service.dart';
import '../models/story_model.dart';
import '../screens/store_screen.dart';
import '../theme/app_colors.dart';
import '../utils/require_sign_in.dart';
import '../utils/snack.dart';

const List<int> _giftOptions = [1, 5, 10];
const int _rupeesPerGift = 10; // ₹10 per Gift

/// Gifts are paid for and sent in one step. Coins cannot be used for Gifts.
Future<void> showGiftSheet(BuildContext context, Story story) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.surface,
    isScrollControlled: true,
    builder: (sheetContext) => SafeArea(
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
              'Gifts are paid for and sent at once. Coins cannot be used.',
              style: TextStyle(color: AppColors.secondaryText),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final n in _giftOptions)
                  OutlinedButton(
                    onPressed: () => _buyAndSend(sheetContext, story, n),
                    child: Text(
                      '$n Gift${n > 1 ? 's' : ''} · ₹${n * _rupeesPerGift}',
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

Future<void> _buyAndSend(BuildContext context, Story story, int gifts) async {
  if (!await requireSignIn(context, reason: 'to send gifts')) return;
  if (!context.mounted) return;

  final result = await startPurchase('gifts_$gifts');
  if (!context.mounted) return;

  switch (result) {
    case PurchaseResult.success:
      final ok = await revenueService.sendGift(story: story, gifts: gifts);
      if (!context.mounted) return;
      if (ok) {
        showAppSnack(
          context,
          'Sent $gifts Gift${gifts > 1 ? 's' : ''} to ${story.creatorName}',
        );
        Navigator.pop(context);
      } else {
        showAppSnack(context, 'Could not send the gift. Please try again.');
      }
    case PurchaseResult.cancelled:
      showAppSnack(context, 'Purchase cancelled');
    case PurchaseResult.failed:
      showAppSnack(context, 'Purchase failed. Please try again.');
    case PurchaseResult.pending:
      showAppSnack(
        context,
        'Payment pending. The gift will be sent when it clears.',
      );
  }
}
