import 'package:parlink_representatives_web/domain/mock/mock_data.dart';
import 'package:parlink_representatives_web/domain/models/citizens.dart';
import 'package:parlink_representatives_web/domain/models/rep_contact_request.dart';

/// درخواست‌های ارتباط با نماینده — داده نمایشی.
abstract final class MockContactRequests {
  static final List<Citizen> _people = MockData.citizens;

  static List<RepContactRequest> items() => [
        RepContactRequest(
          id: 'CT-1',
          trackingNumber: 'PR-1405-00241',
          citizen: _people[0], // علی رضایی
          subject: 'پیگیری یک مسئله',
          description:
              'پیگیری وضعیت پروژه آب‌رسانی روستاهای بخش مرکزی؛ اهالی سه روستا '
              'بیش از دو هفته است که با افت شدید فشار آب و قطعی‌های مکرر '
              'مواجه‌اند و نیاز به اقدام فوری دارد.',
          priority: ContactPriority.urgent,
          dateLabel: '۱۴۰۵/۰۶/۱۲',
          status: ContactActionStatus.pending,
        ),
        RepContactRequest(
          id: 'CT-2',
          trackingNumber: 'PR-1405-00238',
          citizen: _people[2], // حسین محمدی؟ index check
          subject: 'درخواست ملاقات',
          description:
              'درخواست ملاقات حضوری با نماینده برای بررسی مشکل معابر روستای '
              'خود و ارائه درخواست کتبی اهالی درباره آسفالت مسیر اصلی.',
          priority: ContactPriority.important,
          dateLabel: '۱۴۰۵/۰۶/۰۹',
          status: ContactActionStatus.pending,
        ),
        RepContactRequest(
          id: 'CT-3',
          trackingNumber: 'PR-1405-00236',
          citizen: _people[1],
          subject: 'پیگیری یک مسئله',
          description:
              'پیگیری بیمه بیکاری کارگران کارگاه تعطیل‌شده نساجی؛ اسناد کامل '
              'فعالیت و لیست بیمه افراد پیوست شده است.',
          priority: ContactPriority.urgent,
          dateLabel: '۱۴۰۵/۰۶/۰۴',
          status: ContactActionStatus.needsInfo,
          notes: const [
            'برای بررسی نیازمند شماره پرونده بیمه هر یک از افراد هستیم.',
          ],
        ),
        RepContactRequest(
          id: 'CT-4',
          trackingNumber: 'PR-1405-00232',
          citizen: _people[3],
          subject: 'ارائه گزارش',
          description:
              'گزارش میدانی فعالان محلی از پیشرفت ۶۰ درصدی طرح هادی روستا و '
              'پیشنهاد بازدید نماینده از منطقه در هفته جاری.',
          priority: ContactPriority.normal,
          dateLabel: '۱۴۰۵/۰۵/۲۷',
          status: ContactActionStatus.scheduled,
          scheduledTimeLabel: 'سه‌شنبه ۱۴۰۵/۰۶/۱۸، ساعت ۹',
          notes: const [
            'زمان بازدید میدانی هماهنگ و به شهروند اعلام شد.',
          ],
        ),
        RepContactRequest(
          id: 'CT-5',
          trackingNumber: 'PR-1405-00228',
          citizen: _people[4],
          subject: 'درخواست مشاوره',
          description:
              'درخواست راهنمایی درباره مراحل ثبت شرکت تعاونی تولیدی روستایی '
              'و امکان استفاده از تسهیلات اشتغال‌زایی.',
          priority: ContactPriority.normal,
          dateLabel: '۱۴۰۵/۰۵/۱۹',
          status: ContactActionStatus.accepted,
          scheduledTimeLabel: 'شنبه ۱۴۰۵/۰۶/۰۸، ساعت ۱۱',
          notes: const [
            'درخواست پذیرفته شد و زمان ملاقات به شهروند اعلام گردید.',
          ],
        ),
        RepContactRequest(
          id: 'CT-6',
          trackingNumber: 'PR-1405-00221',
          citizen: _people[5],
          subject: 'درخواست ملاقات',
          description:
              'درخواست ملاقات درباره واگذاری زمین در طرح مسکن روستایی؛ '
              'بررسی اولیه نشان داد موضوع خارج از اختیارات دفتر است.',
          priority: ContactPriority.normal,
          dateLabel: '۱۴۰۵/۰۵/۰۲',
          status: ContactActionStatus.rejected,
          notes: const [
            'پس از بررسی، موضوع به مرجع ذی‌صلاح ارجاع و نتیجه به شهروند اعلام شد.',
          ],
        ),
      ];
}
