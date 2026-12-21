import 'package:flutter/foundation.dart';

import '../models/story_model.dart';

const int coinsPerGift = 10; // 10 coins = 1 Gift = ₹10

class WalletRepository extends ChangeNotifier {
  int _coins = 100; // fake starting balance for testing
  int _gifts = 0;
  final Map<String, int> _giftsSentByStory = {};

  int get coins => _coins;
  int get gifts => _gifts;

  /// Gifts sent from this phone to one story.
  int giftsSentTo(String storyId) => _giftsSentByStory[storyId] ?? 0;

  /// A story's total gifts: its base count plus gifts sent from this phone.
  int totalGiftsFor(Story story) => story.totalGifts + giftsSentTo(story.id);

  /// Later: call this only after Play Billing purchase is verified by the server.
  void addCoins(int amount) {
    _coins += amount;
    notifyListeners();
  }

  /// Later: call this only after Play Billing purchase is verified by the server.
  void addGifts(int amount) {
    _gifts += amount;
    notifyListeners();
  }

  /// Spend coins to get Gifts. Returns false if coins are not enough.
  bool convertCoinsToGifts(int giftCount) {
    final cost = giftCount * coinsPerGift;
    if (_coins < cost) return false;
    _coins -= cost;
    _gifts += giftCount;
    notifyListeners();
    return true;
  }

  /// Send Gifts to a story's creator. Returns false if Gifts are not enough.
  bool sendGifts(String storyId, int giftCount) {
    if (_gifts < giftCount) return false;
    _gifts -= giftCount;
    _giftsSentByStory.update(
      storyId,
      (v) => v + giftCount,
      ifAbsent: () => giftCount,
    );
    notifyListeners();
    return true;
  }

  /// Spend coins. Returns false if the balance is too low.
  bool spendCoins(int amount) {
    if (_coins < amount) return false;
    _coins -= amount;
    notifyListeners();
    return true;
  }
}

final walletRepository = WalletRepository();
