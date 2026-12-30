import 'package:flutter/material.dart';

import '../data/wallet_repository.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../utils/count_format.dart';
import '../utils/snack.dart';
import '../utils/require_sign_in.dart';

enum PurchaseResult { success, cancelled, failed, pending }

/// Test switch: change to cancelled, failed or pending to check each message.
const PurchaseResult simulatedResult = PurchaseResult.success;

/// Test version of a Play Billing purchase. Replace the body with the real
/// Play Billing call later. Coins or Gifts are added only after the server
/// verifies the purchase.
Future<PurchaseResult> startPurchase(String productId) async {
  await Future.delayed(const Duration(milliseconds: 800));
  return simulatedResult;
}

class StoreScreen extends StatelessWidget {
  const StoreScreen({super.key});

  // 1 coin = ₹1. Product ids must match the products in Play Console.
  static const _coinPacks = [
    (coins: 50, price: '₹50'),
    (coins: 105, price: '₹100'),
    (coins: 275, price: '₹250'),
    (coins: 575, price: '₹500'),
    (coins: 1200, price: '₹1000'),
    (coins: 3125, price: '₹2500'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Store', style: AppTextStyles.screenTitle),
      ),
      body: ListenableBuilder(
        listenable: walletRepository,
        builder: (context, _) {
          final w = walletRepository;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Balance card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.monetization_on_rounded,
                      color: Color(0xFFFFC83D),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          formatCount(w.coins),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'Coins',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.secondaryText,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Coin packs
              const Text(
                'Coins',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                'Use coins to unlock episodes and chapters.',
                style: TextStyle(fontSize: 12, color: AppColors.secondaryText),
              ),
              const SizedBox(height: 12),
              for (final pack in _coinPacks)
                _PackTile(
                  title: '${pack.coins} coins',
                  price: pack.price,
                  productId: 'coins_${pack.coins}',
                  onSuccess: () => w.purchaseCoins(pack.coins),
                  signInReason: 'to buy coins',
                ),
            ],
          );
        },
      ),
    );
  }
}

/// One pack row. Shows a spinner on the button while its purchase runs.
class _PackTile extends StatefulWidget {
  final String title;
  final String price;
  final String productId;
  final Future<void> Function() onSuccess;
  final String signInReason;

  const _PackTile({
    required this.title,
    required this.price,
    required this.productId,
    required this.onSuccess,
    required this.signInReason,
  });

  @override
  State<_PackTile> createState() => _PackTileState();
}

class _PackTileState extends State<_PackTile> {
  bool _busy = false;

  Future<void> _buy() async {
    if (!await requireSignIn(context, reason: widget.signInReason)) return;
    if (!mounted) return;
    setState(() => _busy = true);
    final result = await startPurchase(widget.productId);
    if (!mounted) return;
    setState(() => _busy = false);

    switch (result) {
      case PurchaseResult.success:
        try {
          await widget.onSuccess();
          if (!mounted) return;
          showAppSnack(context, 'Purchase complete');
        } catch (_) {
          if (!mounted) return;
          showAppSnack(context, 'Could not add coins. Please try again.');
        }
      case PurchaseResult.cancelled:
        showAppSnack(context, 'Purchase cancelled');
      case PurchaseResult.failed:
        showAppSnack(context, 'Purchase failed. Please try again.');
      case PurchaseResult.pending:
        showAppSnack(
          context,
          'Payment pending. Coins will be added when it clears.',
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              widget.title,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
          ),
          ElevatedButton(
            onPressed: _busy ? null : _buy,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.pureWhite,
            ),
            child: _busy
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(widget.price),
          ),
        ],
      ),
    );
  }
}
