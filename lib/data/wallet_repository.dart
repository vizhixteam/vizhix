import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Coins only. Gifts are bought and sent at once, so no Gift balance is kept.
class WalletRepository extends ChangeNotifier {
  int _coins = 0; // loaded from the wallets table

  int get coins => _coins;

  /// Loads the coin balance from the server. Does nothing if nobody is signed in.
  Future<void> refreshCoins() async {
    final uid = Supabase.instance.client.auth.currentUser?.id;
    if (uid == null) return;

    final row = await Supabase.instance.client
        .from('wallets')
        .select('coins')
        .eq('user_id', uid)
        .maybeSingle();

    if (row != null) setCoins((row['coins'] as num).toInt());
  }

  /// Coins bought in the store. The server adds them and returns the new balance.
  Future<void> purchaseCoins(int coins) async {
    final res = await Supabase.instance.client.rpc(
      'grant_test_coins',
      params: {'p_coins': coins},
    );
    final data = res is String
        ? Map<String, dynamic>.from(jsonDecode(res) as Map)
        : Map<String, dynamic>.from(res as Map);
    setCoins((data['coins_left'] as num).toInt());
  }

  /// Set by the server after it changes the balance.
  void setCoins(int value) {
    _coins = value;
    notifyListeners();
  }
}

final walletRepository = WalletRepository();
