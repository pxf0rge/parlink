import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:parlink/features/rewards/data/points_repository.dart';
import 'package:parlink/features/rewards/domain/reward_models.dart';

/// موجودی امتیاز سراسری شهروند + کاتالوگ جوایز.
class PointsStore extends ChangeNotifier {
  PointsStore._();

  static final PointsStore instance = PointsStore._();

  final PointsRepository _repo = PointsRepository();

  int _balance = 0;
  int _badgeCount = 0;
  int _lifetimeEarned = 0;
  bool _loading = false;
  bool _loaded = false;
  String? _error;
  List<RewardOffer> _offers = const [];

  int get balance => _balance;
  int get badgeCount => _badgeCount;
  int get lifetimeEarned => _lifetimeEarned;
  bool get isLoading => _loading;
  bool get hasLoaded => _loaded;
  String? get error => _error;
  List<RewardOffer> get offers => _offers;
  List<RewardOffer> get featuredOffers =>
      _offers.where((o) => o.featured).toList();

  void applyFromHome({
    required int balance,
    required int badgeCount,
    int lifetimeEarned = 0,
  }) {
    _balance = balance;
    _badgeCount = badgeCount;
    if (lifetimeEarned > 0 || _lifetimeEarned == 0) {
      _lifetimeEarned = lifetimeEarned;
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> refresh({bool withOffers = false}) async {
    if (_loading) return;
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final bal = await _repo.fetchBalance();
      _balance = bal.balance;
      _badgeCount = bal.badgeCount;
      _lifetimeEarned = bal.lifetimeEarned;
      if (withOffers) {
        _offers = await _repo.fetchOffers();
      }
      _loaded = true;
    } catch (e) {
      _error = 'بارگذاری امتیاز ناموفق بود.';
      _loaded = true;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<RewardRedemption> redeem(String offerId) async {
    final result = await _repo.redeem(offerId);
    _balance = result.balance;
    notifyListeners();
    return result.redemption;
  }
}
