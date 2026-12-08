import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:parlink/core/datetime/jalali_dates.dart';
import 'package:parlink/features/support/data/support_mock_data.dart';
import 'package:parlink/features/support/data/support_repository.dart';
import 'package:parlink/features/support/domain/support_models.dart';

/// مخزن بخش «درخواست‌های حمایتی».
///
/// در اجرای واقعی (`remoteEnabled`) داده فقط از سرور می‌آید؛ mock فقط برای
/// دموی آفلاین/تست است.
class SupportStore extends ChangeNotifier {
  SupportStore._();

  static final SupportStore instance = SupportStore._();

  /// همگام‌سازی با بک‌اند فقط در اجرای واقعی فعال می‌شود (از main() برنامه).
  static bool remoteEnabled = false;

  final Map<SupportCategory, List<SupportResource>> _resources = {};
  final List<SupportRequestTicket> _requests = [];
  bool _seeded = false;
  bool _remoteSyncStarted = false;
  bool _remoteSyncing = false;
  String? _lastError;

  bool get isSyncing => _remoteSyncing;
  String? get lastError => _lastError;

  void ensureSeeded() {
    if (_seeded) return;
    _seeded = true;
    if (remoteEnabled) {
      for (final category in SupportCategory.values) {
        _resources[category] = [];
      }
      _requests.clear();
      if (!_remoteSyncStarted) {
        _remoteSyncStarted = true;
        unawaited(syncFromServer());
      }
      return;
    }
    for (final category in SupportCategory.values) {
      _resources[category] = List.of(SupportMockData.resources(category));
    }
    _requests
      ..clear()
      ..addAll(SupportMockData.requests());
  }

  List<SupportResource> resources(SupportCategory category) {
    ensureSeeded();
    return List.unmodifiable(_resources[category] ?? const []);
  }

  SupportResource? resourceById(String id) {
    ensureSeeded();
    for (final list in _resources.values) {
      for (final resource in list) {
        if (resource.id == id) return resource;
      }
    }
    return null;
  }

  List<SupportRequestTicket> get requests {
    ensureSeeded();
    return List.unmodifiable(_requests);
  }

  /// همگام‌سازی از سرور: منابع هر دو دسته + پیگیری‌های من.
  Future<void> syncFromServer() async {
    if (!remoteEnabled) return;
    if (_remoteSyncing) return;
    _remoteSyncing = true;
    _lastError = null;
    notifyListeners();
    try {
      final repository = SupportRepository();
      for (final category in SupportCategory.values) {
        try {
          final remote = await repository.fetchResources(category);
          _resources[category] = remote;
        } catch (e) {
          _lastError = 'بارگذاری منابع ناموفق بود.';
        }
      }
      try {
        final tickets = await repository.fetchMyRequests();
        _requests
          ..clear()
          ..addAll(tickets);
      } catch (e) {
        _lastError = 'بارگذاری پیگیری‌ها ناموفق بود.';
      }
    } finally {
      _remoteSyncing = false;
      notifyListeners();
    }
  }

  /// ثبت درخواست روی سرور — در حالت remote تا تأیید سرور صبر می‌کند.
  Future<SupportRequestTicket> requestSupport({
    required SupportCategory category,
    required SupportResource resource,
    Map<String, String> formData = const {},
    int peopleCount = 1,
  }) async {
    ensureSeeded();

    if (remoteEnabled) {
      if (resource.remoteId == null) {
        throw StateError('منبع حمایتی معتبر نیست.');
      }
      final server = await SupportRepository().createRequest(
        category: category,
        resourceRemoteId: resource.remoteId,
        peopleCount: peopleCount,
        formData: formData,
      );
      _requests.insert(0, server);
      notifyListeners();
      return server;
    }

    final ticket = SupportRequestTicket(
      id: 'req-local-${DateTime.now().millisecondsSinceEpoch}',
      trackingCode: _localTrackingCode(category),
      category: category,
      resourceTitle: resource.title,
      status: SupportRequestStatus.submitted,
      createdAtLabel: _todayLabel(),
      peopleCount: peopleCount,
    );
    _requests.insert(0, ticket);
    notifyListeners();
    return ticket;
  }

  /// بارگیری تازه منابع (مثلاً ظرفیت پس از تأیید).
  Future<void> refreshResources(
    SupportCategory category, {
    String? province,
    String? city,
  }) async {
    ensureSeeded();
    if (!remoteEnabled) return;
    try {
      final remote = await SupportRepository().fetchResources(
        category,
        province: province,
        city: city,
      );
      _resources[category] = remote;
      notifyListeners();
    } catch (_) {
      _lastError = 'تازه‌سازی منابع ناموفق بود.';
      notifyListeners();
    }
  }

  /// بررسی اعتباری و تطبیق برنامه‌های وام — آنلاین از سرور، آفلاین شبیه‌سازی.
  Future<LoanCheckResult> loanCheck({
    required int activeLoans,
    required int monthlyIncome,
    required bool isRuralResident,
    required bool repaidLoanBefore,
    int age = 0,
  }) async {
    ensureSeeded();
    if (remoteEnabled) {
      return SupportRepository().loanCheck(
        activeLoans: activeLoans,
        monthlyIncome: monthlyIncome,
        isRuralResident: isRuralResident,
        repaidLoanBefore: repaidLoanBefore,
        age: age,
      );
    }

    var score = 650 - activeLoans * 40 + (repaidLoanBefore ? 40 : 0);
    if (monthlyIncome >= 20000000) {
      score += 60;
    } else if (monthlyIncome >= 10000000) {
      score += 30;
    } else if (monthlyIncome > 0) {
      score += 10;
    }
    score = score.clamp(300, 850);

    final all = <LoanProgramMatch>[
      const LoanProgramMatch(
        title: 'وام مسکن روستایی',
        orgName: 'بنیاد مسکن انقلاب اسلامی',
        description: 'تسهیلات ساخت/تعمیر مسکن روستایی با کارمزد پایین',
        amountLabel: 'تا ۵۰۰ میلیون تومان',
        eligibilityNotes: 'ساکن روستا یا شهر زیر ۲۵ هزار نفر؛ فاقد مسکن',
        minCreditScore: 560,
        forRural: true,
      ),
      const LoanProgramMatch(
        title: 'وام قرض‌الحسنه اضطراری',
        orgName: 'کمیته امداد',
        description: 'پرداخت سریع نیاز ضروری خانوار',
        amountLabel: 'تا ۵۰ میلیون تومان',
        eligibilityNotes: 'بدون وام معوق؛ معرفی مددکاری',
        minCreditScore: 480,
      ),
      const LoanProgramMatch(
        title: 'وام اشتغال‌زایی',
        orgName: 'صندوق کارآفرینی امید',
        description: 'تسهیلات ایجاد کسب‌وکار خرد',
        amountLabel: 'تا ۳۰۰ میلیون تومان',
        eligibilityNotes: 'طرح کسب‌وکار مصوب',
        minCreditScore: 600,
      ),
    ];

    final eligible = all
        .where(
          (p) =>
              score >= p.minCreditScore &&
              (!p.forRural || isRuralResident) &&
              activeLoans <= (p.forRural ? 1 : 2),
        )
        .toList();

    return LoanCheckResult(
      creditScore: score,
      activeLoans: activeLoans,
      isRuralResident: isRuralResident,
      eligiblePrograms: eligible,
      note: eligible.isEmpty
          ? 'در حال حاضر برنامه وام منطبقی پیدا نشد؛ با بهبود وضعیت اعتباری دوباره بررسی کنید.'
          : 'بر اساس بررسی اعتباری، این برنامه‌ها به شما تعلق می‌گیرد.',
    );
  }

  @visibleForTesting
  void resetDemo() {
    _seeded = false;
    _remoteSyncStarted = false;
    _remoteSyncing = false;
    _lastError = null;
    _resources.clear();
    _requests.clear();
  }

  static String _localTrackingCode(SupportCategory category) {
    final prefix = category == SupportCategory.accommodation ? 'SKN' : 'WAM';
    final stamp = DateTime.now().millisecondsSinceEpoch % 100000;
    return '$prefix-LOCAL-$stamp';
  }

  static String _todayLabel() => JalaliDates.format(DateTime.now());
}
