import '../models/story_model.dart';

/// Every money-related action goes through here.
/// Now: local test version. Later: a server version with the same methods.
abstract class RevenueService {
  Future<bool> unlockWithCoins({required Story story, required int episode});

  Future<bool> unlockWithAd({required Story story, required int episode});

  Future<bool> sendFlame({required Story story, required int flames});

  void recordBannerImpression({required Story story, required int episode});

  Future<void> flushImpressions();
}
