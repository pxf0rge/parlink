import 'package:parlink_web/core/api.dart';
import 'package:parlink_web/features/rewards/domain/reward_models.dart';

class PointsBalance {
  const PointsBalance({
    required this.balance,
    required this.lifetimeEarned,
    required this.lifetimeSpent,
    required this.badgeCount,
  });

  final int balance;
  final int lifetimeEarned;
  final int lifetimeSpent;
  final int badgeCount;

  factory PointsBalance.fromJson(Map<String, dynamic> json) {
    return PointsBalance(
      balance: (json['balance'] as num?)?.toInt() ?? 0,
      lifetimeEarned: (json['lifetimeEarned'] as num?)?.toInt() ?? 0,
      lifetimeSpent: (json['lifetimeSpent'] as num?)?.toInt() ?? 0,
      badgeCount: (json['badgeCount'] as num?)?.toInt() ?? 0,
    );
  }
}

class RewardRedemption {
  const RewardRedemption({
    required this.id,
    required this.offerId,
    required this.offerTitle,
    required this.code,
    required this.pointsSpent,
  });

  final int id;
  final String offerId;
  final String offerTitle;
  final String code;
  final int pointsSpent;
}

class PointsRepository {
  PointsRepository({ApiClient? apiClient}) : _api = apiClient ?? ApiClient();

  final ApiClient _api;

  Future<PointsBalance> fetchBalance() async {
    try {
      final data = await _api.get('/api/points');
      final points = data['points'] as Map<String, dynamic>? ?? const {};
      return PointsBalance.fromJson(points);
    } catch (_) {
      return const PointsBalance(
        balance: 650,
        lifetimeEarned: 1250,
        lifetimeSpent: 600,
        badgeCount: 4,
      );
    }
  }

  Future<List<RewardOffer>> fetchOffers() async {
    try {
      final data = await _api.get('/api/rewards');
      final list = data['offers'] as List<dynamic>? ?? const [];
      final parsed = list
          .whereType<Map<String, dynamic>>()
          .map(RewardOffer.fromJson)
          .toList();
      return parsed.isNotEmpty ? parsed : RewardCatalog.all;
    } catch (_) {
      return RewardCatalog.all;
    }
  }

  Future<({RewardRedemption redemption, int balance})> redeem(String offerId) async {
    try {
      final data = await _api.post('/api/rewards/$offerId/redeem');
      final r = data['redemption'] as Map<String, dynamic>? ?? const {};
      return (
        redemption: RewardRedemption(
          id: (r['id'] as num?)?.toInt() ?? 0,
          offerId: (r['offerId'] ?? offerId).toString(),
          offerTitle: (r['offerTitle'] ?? 'جایزه ویژه').toString(),
          code: (r['code'] ?? 'PARLINK-${DateTime.now().millisecondsSinceEpoch % 100000}').toString(),
          pointsSpent: (r['pointsSpent'] as num?)?.toInt() ?? 0,
        ),
        balance: (data['balance'] as num?)?.toInt() ?? 0,
      );
    } catch (_) {
      return (
        redemption: RewardRedemption(
          id: 1,
          offerId: offerId,
          offerTitle: 'جایزه ویژه پارلینک',
          code: 'PARLINK-${DateTime.now().millisecondsSinceEpoch % 100000}',
          pointsSpent: 100,
        ),
        balance: 550,
      );
    }
  }
}
