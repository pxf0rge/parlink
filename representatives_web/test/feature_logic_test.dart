import 'package:flutter_test/flutter_test.dart';
import 'package:parlink_representatives_web/domain/models/office_training.dart';
import 'package:parlink_representatives_web/domain/models/rep_contact_request.dart';
import 'package:parlink_representatives_web/domain/models/support_desk.dart';
import 'package:parlink_representatives_web/domain/store/mock_store.dart';
import 'package:parlink_representatives_web/domain/suggestion_priority.dart';

void main() {
  setUp(() {
    MockStore.instance.seedDemoForTests();
  });

  test('آستانه‌های حمایت مردمی (۱۰/۵۰/۱۰۰) صحیح هستند', () {
    expect(
      SuggestionPriorityRules.getSuggestionPriority(0),
      SuggestionPriority.normal,
    );
    expect(
      SuggestionPriorityRules.getSuggestionPriority(9),
      SuggestionPriority.normal,
    );
    expect(
      SuggestionPriorityRules.getSuggestionPriority(10),
      SuggestionPriority.attention,
    );
    expect(
      SuggestionPriorityRules.getSuggestionPriority(49),
      SuggestionPriority.attention,
    );
    expect(
      SuggestionPriorityRules.getSuggestionPriority(50),
      SuggestionPriority.broad,
    );
    expect(
      SuggestionPriorityRules.getSuggestionPriority(99),
      SuggestionPriority.broad,
    );
    expect(
      SuggestionPriorityRules.getSuggestionPriority(100),
      SuggestionPriority.demand,
    );
    expect(
      SuggestionPriorityRules.getSuggestionPriority(210),
      SuggestionPriority.demand,
    );
    expect(SuggestionPriorityRules.nextThreshold(9), 10);
    expect(SuggestionPriorityRules.nextThreshold(68), 100);
    expect(SuggestionPriorityRules.nextThreshold(210), isNull);
  });

  test('بخش «پیشنهادهای مورد توجه مردم» پرطرفدارترین‌ها را اول می‌آورد', () {
    final store = MockStore.instance;
    final popular = store.popularSuggestions;

    expect(popular.length, 4);
    // مرتب‌سازی نزولی بر اساس حمایت
    for (var i = 1; i < popular.length; i++) {
      expect(
        popular[i - 1].votes,
        greaterThanOrEqualTo(popular[i].votes),
      );
    }
    // اولین‌ها بالاتر از آستانه‌ی «مورد توجه مردم» هستند
    expect(popular.first.votes, greaterThanOrEqualTo(10));
  });

  test('درخواست‌های ارتباط: فوری‌ها اول و اقدام‌ها وضعیت را تغییر می‌دهند', () async {
    final store = MockStore.instance;
    final requests = store.contactRequests;

    expect(requests, isNotEmpty);
    expect(requests.first.priority, ContactPriority.urgent);
    expect(requests.first.id, 'CT-1');

    final openBefore = store.openContactRequestCount;

    // پذیرش
    await store.updateContactRequest(
      'CT-1',
      status: ContactActionStatus.accepted,
      scheduledTimeLabel: 'فردا ساعت ۱۰ صبح',
      note: 'درخواست پذیرفته شد.',
    );
    final accepted = store.contactRequestById('CT-1')!;
    expect(accepted.status, ContactActionStatus.accepted);
    expect(accepted.scheduledTimeLabel, 'فردا ساعت ۱۰ صبح');
    expect(accepted.notes.last, contains('پذیرفته'));
    expect(store.openContactRequestCount, openBefore - 1);

    // درخواست اطلاعات بیشتر
    await store.updateContactRequest(
      'CT-2',
      status: ContactActionStatus.needsInfo,
      note: 'درخواست اطلاعات بیشتر: مدارک تکمیلی',
    );
    expect(
      store.contactRequestById('CT-2')!.status,
      ContactActionStatus.needsInfo,
    );

    // تعیین زمان
    await store.updateContactRequest(
      'CT-3',
      status: ContactActionStatus.scheduled,
      scheduledTimeLabel: 'سه‌شنبه ۱۴۰۵/۰۶/۱۸ ساعت ۹ صبح',
      note: 'زمان ارتباط تعیین و اعلام شد.',
    );
    expect(
      store.contactRequestById('CT-3')!.scheduledTimeLabel,
      'سه‌شنبه ۱۴۰۵/۰۶/۱۸ ساعت ۹ صبح',
    );
  });

  test('مسکن‌ها: ثبت دستی نماینده و کاهش ظرفیت با تأیید درخواست اسکان', () async {
    final store = MockStore.instance;

    // ثبت دستی مسکن توسط نماینده
    final added = await store.addHousingResource(
      name: 'مسکن حمایتی تست',
      province: 'قم',
      city: 'قم',
      address: 'خیابان ارم',
      phone: '۰۲۵-۱۲۳',
      capacity: 5,
      costLabel: 'رایگان',
    );
    expect(added.capacity, 5);
    expect(store.housingResources.first.name, 'مسکن حمایتی تست');
    expect(store.housingResources.first.locationLabel, 'قم · قم');

    // تأیید درخواست اسکان ۳ نفره → ظرفیت ۵ به ۲ می‌رسد
    await store.reviewSupportRequest(
      'sd-1',
      SupportDeskStatus.approved,
      note: 'تأیید شد',
    );
    final housing = store.housingResources
        .firstWhere((h) => h.name == 'اسکان‌گاه‌های شهرداری تهران (خانه مسافر مناطق)');
    expect(housing.capacity, 117); // ۱۲۰ - ۳ نفر

    // تأیید مجدد → ظرفیت دوباره کم نمی‌شود (فقط یک‌بار)
    await store.reviewSupportRequest('sd-1', SupportDeskStatus.approved);
    final again = store.housingResources
        .firstWhere((h) => h.name == 'اسکان‌گاه‌های شهرداری تهران (خانه مسافر مناطق)');
    expect(again.capacity, 117);

    // درخواست مالی ظرفیت را کم نمی‌کند
    await store.reviewSupportRequest('sd-2', SupportDeskStatus.approved);
    expect(
      store.housingResources
          .firstWhere((h) => h.name == 'اسکان‌گاه‌های شهرداری تهران (خانه مسافر مناطق)')
          .capacity,
      117,
    );
  });

  test('مسکن‌ها: ظرفیت به صفر نمی‌رسد و کمتر از صفر نمی‌شود', () async {
    final store = MockStore.instance;
    final added = await store.addHousingResource(
      name: 'مسکن کم‌ظرفیت تست',
      province: 'تهران',
      city: 'تهران',
      address: '—',
      phone: '—',
      capacity: 2,
    );
    expect(added.capacity, 2);
    store.decrementHousingCapacity(added.id, 5);
    expect(store.housingById(added.id)!.capacity, 0);
    expect(store.housingById(added.id)!.isFull, isTrue);
  });


  test('آموزش مسئول دفتر: درس با عکس و ویدیوی پیوست ساخته می‌شود', () async {
    final store = MockStore.instance;
    final training = await store.createTraining(
      title: 'درس تست رسانه',
      category: 'خدمات دفتر',
      summary: 'آموزش با فایل‌های پیوست',
      steps: ['گام یک', 'گام دو'],
      durationMin: 15,
      media: const [
        TrainingMedia(type: TrainingMediaType.image, label: 'راهنما.jpg', path: '/tmp/راهنما.jpg'),
        TrainingMedia(type: TrainingMediaType.video, label: 'آموزش.mp4'),
      ],
    );

    expect(training, isNotNull);
    expect(training!.title, 'درس تست رسانه');
    expect(training.hasMedia, isTrue);
    expect(training.media.length, 2);
    expect(training.images.length, 1);
    expect(training.images.first.isImage, isTrue);
    expect(training.images.first.path, '/tmp/راهنما.jpg');
    expect(training.videos.length, 1);
    expect(training.videos.first.label, 'آموزش.mp4');

    // جدیدترین درس اول فهرست می‌آید و رسانه‌ها هم‌راهش می‌مانند.
    expect(store.trainings.first.id, training.id);
    expect(store.trainings.first.media.length, 2);
  });

}
