import '../models/story_model.dart';
import 'impression_batcher.dart';
import 'revenue_service.dart';
import 'unlock_repository.dart';
import 'wallet_repository.dart';

class LocalRevenueService implements RevenueService {
  final _impressions = ImpressionBatcher();

  @override
  Future<bool> unlockWithCoins({
    required Story story,
    required String language,
    required int episode,
  }) async => unlockRepository.unlockWithCoins(story, language, episode);

  @override
  Future<bool> unlockWithAd({
    required Story story,
    required String language,
    required int episode,
  }) async => unlockRepository.unlockWithAd(story, language, episode);

  @override
  Future<bool> sendGift({required Story story, required int gifts}) async =>
      walletRepository.sendGifts(story.id, gifts);

  @override
  void recordBannerImpression({required Story story, required int episode}) =>
      _impressions.add(story.id, episode);

  @override
  Future<void> flushImpressions() => _impressions.flush();
}

final revenueService = LocalRevenueService();
