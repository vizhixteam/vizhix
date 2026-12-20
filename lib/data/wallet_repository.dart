import 'package:flutter/foundation.dart';

import '../models/story_model.dart';

const int coinsPerFlame = 10; // 10 coins = 1 Flame = ₹10

class WalletRepository extends ChangeNotifier {
  int _coins = 100; // fake starting balance for testing
  int _flames = 0;
  final Map<String, int> _flamesSentByStory = {};

  /// Story's total Flames: its base count plus Flames sent from this phone.
  int totalFlamesFor(Story story) => story.totalFlames + flamesSentTo(story.id);

  int get coins => _coins;
  int get flames => _flames;
  int flamesSentTo(String storyId) => _flamesSentByStory[storyId] ?? 0;

  /// Later: call this only after Play Billing purchase is verified by the server.
  void addCoins(int amount) {
    _coins += amount;
    notifyListeners();
  }

  /// Later: call this only after Play Billing purchase is verified by the server.
  void addFlames(int amount) {
    _flames += amount;
    notifyListeners();
  }

  /// Spend coins to get Flames. Returns false if coins are not enough.
  bool convertCoinsToFlames(int flameCount) {
    final cost = flameCount * coinsPerFlame;
    if (_coins < cost) return false;
    _coins -= cost;
    _flames += flameCount;
    notifyListeners();
    return true;
  }

  /// Send Flames to a story's creator. Returns false if Flames are not enough.
  bool sendFlames(String storyId, int flameCount) {
    if (_flames < flameCount) return false;
    _flames -= flameCount;
    _flamesSentByStory.update(
      storyId,
      (v) => v + flameCount,
      ifAbsent: () => flameCount,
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
