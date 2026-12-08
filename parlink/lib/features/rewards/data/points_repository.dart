import 'package:parlink/core/auth/app_services.dart';
import 'package:parlink/core/network/api_client.dart';
import 'package:parlink/features/rewards/domain/points_ledger_entry.dart';
import 'package:parlink/features/rewards/domain/reward_models.dart';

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
  PointsRepository({ApiClient? apiClient})
      : _api = apiClient ?? AppServices.apiClient;

  final ApiClient _api;

  Future<PointsBalance> fetchBalance() async {
    final data = await _api.get('/api/points');
    final points = data['points'] as Map<String, dynamic>? ?? const {};
    return PointsBalance.fromJson(points);
  }

  Future<List<PointsLedgerEntry>> fetchLedger({int limit = 50}) async {
    final data = await _api.get('/api/points/ledger?limit=$limit');
    final list = data['entries'] as List<dynamic>? ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(PointsLedgerEntry.fromJson)
        .toList();
  }

  Future<List<RewardOffer>> fetchOffers() async {
    final data = await _api.get('/api/rewards');
    final list = data['offers'] as List<dynamic>? ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(RewardOffer.fromJson)
        .toList();
  }

  Future<({RewardRedemption redemption, int balance})> redeem(String offerId) async {
    final data = await _api.post('/api/rewards/$offerId/redeem');
    final r = data['redemption'] as Map<String, dynamic>? ?? const {};
    return (
      redemption: RewardRedemption(
        id: (r['id'] as num?)?.toInt() ?? 0,
        offerId: (r['offerId'] ?? '').toString(),
        offerTitle: (r['offerTitle'] ?? '').toString(),
        code: (r['code'] ?? '').toString(),
        pointsSpent: (r['pointsSpent'] as num?)?.toInt() ?? 0,
      ),
      balance: (data['balance'] as num?)?.toInt() ?? 0,
    );
  }
}
