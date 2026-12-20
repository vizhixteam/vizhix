import 'package:flutter/foundation.dart';

class SubscriptionRepository extends ChangeNotifier {
  // Story ids the user subscribed to. Later: loaded from the server per user.
  final Set<String> _subscribed = {};

  Iterable<String> get subscribedIds => _subscribed;

  bool isSubscribed(String storyId) => _subscribed.contains(storyId);

  /// Returns true if now subscribed, false if now unsubscribed.
  bool toggle(String storyId) {
    if (_subscribed.contains(storyId)) {
      _subscribed.remove(storyId);
      notifyListeners();
      return false;
    }
    _subscribed.add(storyId);
    notifyListeners();
    return true;
  }
}

final subscriptionRepository = SubscriptionRepository();
