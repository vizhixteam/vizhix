import '../models/story_model.dart';

/// Every money-related action goes through this contract.
abstract class RevenueService {
  Future<bool> unlockWithCoins({
    required Story story,
    required String language,
    required int episode,
  });

  Future<bool> unlockWithAd({
    required Story story,
    required String language,
    required int episode,
  });

  Future<bool> sendGift({required Story story, required int gifts});

  void recordBannerImpression({required Story story, required int episode});

  Future<void> flushImpressions();
}
