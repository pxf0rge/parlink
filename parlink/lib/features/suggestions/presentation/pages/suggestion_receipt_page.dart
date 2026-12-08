import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:parlink/core/utils/persian_digits.dart';
import 'package:parlink/features/suggestions/presentation/pages/my_suggestions_tracking_page.dart';

/// صفحه تأیید و رسید نهایی ثبت پیشنهاد (ایده‌تان به دست ما رسید)
class SuggestionReceiptPage extends StatelessWidget {
  const SuggestionReceiptPage({
    required this.suggestionCode,
    required this.title,
    this.targetOffice = 'دفتر مریم راد',
    this.submissionDate = '۷ مهر ۱۴۰۵',
    this.isPublic = true,
    super.key,
  });

  final String suggestionCode;
  final String title;
  final String targetOffice;
  final String submissionDate;
  final bool isPublic;

  void _copyCode(BuildContext context) {
    Clipboard.setData(ClipboardData(text: suggestionCode));
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text(
          'کد پیشنهاد در حافظه کپی شد',
          style: TextStyle(fontFamily: 'Vazirmatn'),
        ),
        backgroundColor: const Color(0xFF065A42),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final codeFa = PersianDigits.toPersian(suggestionCode);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_forward_rounded, color: Color(0xFF0F2925)),
            onPressed: () => Navigator.of(context).pop(),
          ),
          centerTitle: true,
          title: const Text(
            'پیشنهاد ثبت شد',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F2925),
            ),
          ),
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // تصویرسازی ۳بعدی موفقیت و هدر
                      Center(
                        child: Image.asset(
                          'assets/images/3d/hero_submission_success.png',
                          width: 140,
                          height: 140,
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) => const Icon(
                            Icons.check_circle_rounded,
                            size: 80,
                            color: Color(0xFF065A42),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'ایده‌تان به دست ما رسید',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF0F2925),
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'از همین‌جا، پاسخ و مسیر بررسی را دنبال کنید.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 13,
                          color: Color(0xFF64748B),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // کارت خلاصه وضعیت پیشنهاد
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x08000000),
                              blurRadius: 10,
                              offset: Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              title,
                              style: const TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF0F2925),
                              ),
                            ),
                            const SizedBox(height: 14),

                            // ردیف‌های متادیتا
                            _buildMetaRow(
                              label: 'کد پیشنهاد',
                              value: codeFa,
                              action: InkWell(
                                onTap: () => _copyCode(context),
                                borderRadius: BorderRadius.circular(8),
                                child: const Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.copy_rounded, size: 15, color: Color(0xFF065A42)),
                                      SizedBox(width: 4),
                                      Text(
                                        'کپی',
                                        style: TextStyle(
                                          fontFamily: 'Vazirmatn',
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF065A42),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const Divider(height: 18, color: Color(0xFFF1F5F9)),
                            _buildMetaRow(
                              label: 'مقصد بررسی',
                              value: targetOffice,
                            ),
                            const Divider(height: 18, color: Color(0xFFF1F5F9)),
                            _buildMetaRow(
                              label: 'ثبت',
                              value: submissionDate,
                            ),
                            const SizedBox(height: 16),

                            // بج‌های موازی وضعیت دوگانه (GAP-SG-013)
                            _buildDualStatusBadges(),

                            const SizedBox(height: 12),
                            // متن پانویس وضعیت
                            if (isPublic)
                              const Text(
                                'پیشنهاد هنوز عمومی نشده است و پس از بررسی منتشر می‌شود.',
                                style: TextStyle(
                                  fontFamily: 'Vazirmatn',
                                  fontSize: 11.5,
                                  color: Color(0xFF64748B),
                                ),
                              )
                            else
                              const Text(
                                'این پیشنهاد خصوصی است و فقط دفتر مربوطه آن را می‌بیند.',
                                style: TextStyle(
                                  fontFamily: 'Vazirmatn',
                                  fontSize: 11.5,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // کارت «حالا چه می‌شود؟»
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF0FDF4),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: const Color(0xFFBBF7D0)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'حالا چه می‌شود؟',
                              style: TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF166534),
                              ),
                            ),
                            const SizedBox(height: 12),
                            _buildNextStepItem(
                              index: '۱',
                              text: 'متن برای انتشار بررسی می‌شود.',
                            ),
                            const SizedBox(height: 8),
                            _buildNextStepItem(
                              index: '۲',
                              text: 'پاسخ دفتر در همین پیشنهاد ثبت می‌شود.',
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ),

              // نوار دکمه‌های پایینی (GAP-SG-014)
              Container(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: FilledButton.icon(
                        onPressed: () {
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const MySuggestionsTrackingPage(),
                            ),
                          );
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF065A42),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        icon: const Icon(Icons.search_rounded, size: 20),
                        label: const Text(
                          'پیگیری پیشنهاد',
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: OutlinedButton.icon(
                        onPressed: () => Navigator.of(context).pop(),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF0F2925),
                          side: const BorderSide(color: Color(0xFFCBD5E1)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        icon: const Icon(Icons.arrow_back_rounded, size: 18),
                        label: const Text(
                          'بازگشت به پیشنهادهای مردم',
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMetaRow({
    required String label,
    required String value,
    Widget? action,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 12.5,
            color: Color(0xFF64748B),
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              value,
              style: const TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0F2925),
              ),
            ),
            if (action != null) ...[
              const SizedBox(width: 8),
              action,
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildDualStatusBadges() {
    return Row(
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF3C7),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFF59E0B).withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                Image.asset(
                  'assets/images/3d/icon_3d_doc_globe.png',
                  width: 24,
                  height: 24,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const Icon(Icons.public_rounded, size: 20, color: Color(0xFFD97706)),
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'انتشار عمومی',
                        style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 10.5, color: Color(0xFF78350F)),
                      ),
                      Text(
                        'در انتظار بررسی',
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFFB45309),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFDCFCE7),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                Image.asset(
                  'assets/images/3d/icon_3d_doc_user.png',
                  width: 24,
                  height: 24,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const Icon(Icons.person_pin_rounded, size: 20, color: Color(0xFF15803D)),
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'بررسی دفتر',
                        style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 10.5, color: Color(0xFF064E3B)),
                      ),
                      Text(
                        'در صف بررسی',
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF15803D),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNextStepItem({
    required String index,
    required String text,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 20,
          height: 20,
          decoration: const BoxDecoration(
            color: Color(0xFF16A34A),
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Text(
            index,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: Color(0xFF166534),
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}
