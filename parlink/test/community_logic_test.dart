import 'package:flutter_test/flutter_test.dart';
import 'package:parlink/features/community/data/community_store.dart';
import 'package:parlink/features/contact_requests/data/contact_request_store.dart';
import 'package:parlink/features/media/data/media_store.dart';
import 'package:parlink/features/media/domain/media_models.dart';
import 'package:parlink/features/suggestions/domain/suggestion_priority.dart';

void main() {
  setUp(() {
    CommunityStore.instance.resetDemo();
    ContactRequestStore.instance.resetDemo();
    MediaStore.instance.resetDemo();
  });

  test('آستانه‌های حمایت مردمی (۱۰/۵۰/۱۰۰) صحیح هستند', () {
    expect(
      SuggestionPriorityRules.getSuggestionPriority(9),
      SuggestionPriority.normal,
    );
    expect(
      SuggestionPriorityRules.getSuggestionPriority(10),
      SuggestionPriority.attention,
    );
    expect(
      SuggestionPriorityRules.getSuggestionPriority(50),
      SuggestionPriority.broad,
    );
    expect(
      SuggestionPriorityRules.getSuggestionPriority(100),
      SuggestionPriority.demand,
    );
  });

  test('حمایت روی پیشنهاد: شمارنده زیاد می‌شود و از حمایت تکراری جلوگیری می‌شود', () {
    final store = CommunityStore.instance;
    final before = store.byId('COM-104')!;

    expect(before.supportCount, 9);
    expect(before.supportedByMe, isFalse);

    store.toggleSupport('COM-104');
    final afterOneTap = store.byId('COM-104')!;
    expect(afterOneTap.supportCount, 10);
    expect(afterOneTap.supportedByMe, isTrue);

    // لمس دوباره حمایت را برمی‌دارد (جلوگیری از شمارش تکراری)
    store.toggleSupport('COM-104');
    final afterTwoTaps = store.byId('COM-104')!;
    expect(afterTwoTaps.supportCount, 9);
    expect(afterTwoTaps.supportedByMe, isFalse);

    store.support('COM-104');
    store.support('COM-104');
    expect(store.byId('COM-104')!.supportCount, 10);
    expect(store.byId('COM-104')!.supportedByMe, isTrue);
  });

  test('فهرست پیشنهادها پرمخاطب‌ترین‌ها را اول نشان می‌دهد', () {
    final store = CommunityStore.instance;
    final items = store.suggestions;
    expect(items.first.id, 'COM-101'); // ۱۲۴ حمایت
    expect(items.first.supportCount, 124);
    for (var i = 1; i < items.length; i++) {
      expect(items[i - 1].supportCount, greaterThanOrEqualTo(items[i].supportCount));
    }
  });

  test('ثبت درخواست ارتباط: متد store دیگر دمو seed نمی‌کند', () {
    final store = ContactRequestStore.instance;
    expect(store.requests, isEmpty);
    expect(store.hasLoaded, isFalse);
  });

  test('ثبت‌نام رسانه: در انتظار تأیید و پس از شبیه‌سازی تأیید، تأییدشده', () {
    final store = MediaStore.instance;
    expect(store.verifiedMedia, isNotEmpty);

    final registration = store.registerMedia(
      name: 'خبرگزاری نمونه',
      type: MediaType.newsAgency,
      managerName: 'علی توکلی',
      province: 'خراسان جنوبی',
      city: 'بیرجند',
      licenseNumber: '۱۲۳۴۵',
      licenseIssuer: 'هیئت نظارت بر مطبوعات',
      licenseExpiryLabel: '۱۴۰۶/۰۹/۰۱',
      submittedDateLabel: '۱۴۰۵/۰۶/۱۲',
    );

    expect(registration.status, MediaVerificationStatus.pending);
    expect(store.myRegistration?.status, MediaVerificationStatus.pending);

    final approved = store.approveMyMedia();
    expect(approved.status, MediaVerificationStatus.verified);

    // رسانه در فهرست تأییدشده و محتوای شبکه ظاهر می‌شود
    expect(
      store.verifiedMedia.any((m) => m.name == 'خبرگزاری نمونه'),
      isTrue,
    );
    expect(
      store.posts.any((p) => p.mediaName == 'خبرگزاری نمونه'),
      isTrue,
    );
  });
}
