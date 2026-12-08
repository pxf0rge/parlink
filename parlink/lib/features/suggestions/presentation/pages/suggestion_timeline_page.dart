import 'package:flutter/material.dart';
import 'package:parlink/core/network/api_exception.dart';
import 'package:parlink/core/utils/persian_digits.dart';
import 'package:parlink/core/widgets/verified_seal.dart';
import 'package:parlink/features/suggestions/data/suggestions_repository.dart';
import 'package:parlink/features/suggestions/domain/models/suggestion_models.dart';

/// مسیر بررسی پیشنهاد (روند بررسی پیشنهاد - SCR-03) مبتنی بر رویدادهای زنده API
class SuggestionTimelinePage extends StatefulWidget {
  const SuggestionTimelinePage({
    super.key,
    this.suggestion,
    this.suggestionId,
    this.title,
    this.code,
    this.officeName,
  });

  final Suggestion? suggestion;
  final String? suggestionId;
  final String? title;
  final String? code;
  final String? officeName;

  @override
  State<SuggestionTimelinePage> createState() => _SuggestionTimelinePageState();
}

class _SuggestionTimelinePageState extends State<SuggestionTimelinePage> {
  final _repo = SuggestionsRepository();
  Suggestion? _suggestion;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _suggestion = widget.suggestion;
    _fetchDetails();
  }

  String get _effectiveId {
    if (_suggestion != null && _suggestion!.id.isNotEmpty) return _suggestion!.id;
    if (widget.suggestionId != null && widget.suggestionId!.isNotEmpty) return widget.suggestionId!;
    if (widget.code != null && widget.code!.isNotEmpty) return widget.code!;
    return '';
  }

  Future<void> _fetchDetails() async {
    final id = _effectiveId;
    if (id.isEmpty) {
      setState(() {
        _loading = false;
        if (_suggestion == null) {
          _error = 'شناسه پیشنهاد نامعتبر است.';
        }
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final fetched = await _repo.fetchById(id);
      if (mounted) {
        setState(() {
          _suggestion = fetched;
          _loading = false;
        });
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = 'خطا در بارگذاری اطلاعات مسیر بررسی.';
          _loading = false;
        });
      }
    }
  }

  String _statusLabel(SuggestionStatus? status) {
    return switch (status) {
      SuggestionStatus.pending => 'در انتظار بررسی',
      SuggestionStatus.underReview => 'در حال بررسی',
      SuggestionStatus.approved => 'تأیید شده',
      SuggestionStatus.rejected => 'رد شده',
      SuggestionStatus.published => 'منتشر شده',
      SuggestionStatus.archived => 'بایگانی شده',
      null => 'نامشخص',
    };
  }

  @override
  Widget build(BuildContext context) {
    final effectiveTitle = _suggestion?.title ?? widget.title ?? 'پیشنهاد';
    final rawCode = _effectiveId;
    final effectiveCode = rawCode.isNotEmpty
        ? PersianDigits.toPersian(rawCode)
        : (widget.code != null ? PersianDigits.toPersian(widget.code!) : '---');
    final effectiveOffice = _suggestion?.targetOfficeName ?? widget.officeName ?? 'دفتر مخاطب';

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
            'مسیر بررسی',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F2925),
            ),
          ),
        ),
        body: SafeArea(
          child: _loading && _suggestion == null
              ? const Center(
                  child: CircularProgressIndicator(color: Color(0xFF0F5B44)),
                )
              : _error != null && _suggestion == null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.error_outline_rounded, color: Color(0xFFDC2626), size: 48),
                            const SizedBox(height: 12),
                            Text(
                              _error!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 14, color: Color(0xFF64748B)),
                            ),
                            const SizedBox(height: 16),
                            FilledButton(
                              onPressed: _fetchDetails,
                              style: FilledButton.styleFrom(backgroundColor: const Color(0xFF0F5B44)),
                              child: const Text('تلاش مجدد', style: TextStyle(fontFamily: 'Vazirmatn')),
                            ),
                          ],
                        ),
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: _fetchDetails,
                      color: const Color(0xFF0F5B44),
                      child: Column(
                        children: [
                          Expanded(
                            child: SingleChildScrollView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  // کارت فشرده سربرگ
                                  Container(
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(18),
                                      border: Border.all(color: const Color(0xFFE2E8F0)),
                                    ),
                                    child: Row(
                                      children: [
                                        Image.asset(
                                          'assets/images/3d/book_stack_3d.webp',
                                          width: 60,
                                          height: 60,
                                          fit: BoxFit.contain,
                                          errorBuilder: (_, _, _) => const Icon(
                                            Icons.menu_book_rounded,
                                            size: 40,
                                            color: Color(0xFF0F5B44),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                effectiveTitle,
                                                style: const TextStyle(
                                                  fontFamily: 'Vazirmatn',
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.w800,
                                                  color: Color(0xFF0F2925),
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                'کد $effectiveCode • $effectiveOffice',
                                                style: const TextStyle(
                                                  fontFamily: 'Vazirmatn',
                                                  fontSize: 12,
                                                  color: Color(0xFF64748B),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 14),

                                  // بج وضعیت پیشنهاد
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFE0F4EE),
                                            borderRadius: BorderRadius.circular(12),
                                            border: Border.all(color: const Color(0xFFA3DEC9)),
                                          ),
                                          child: Row(
                                            children: [
                                              const Icon(Icons.public_rounded, size: 18, color: Color(0xFF0F5B44)),
                                              const SizedBox(width: 6),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    const Text(
                                                      'وضعیت انتشار',
                                                      style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 10, color: Color(0xFF0F5B44)),
                                                    ),
                                                    Text(
                                                      _suggestion?.publishToPeopleNetwork == true ? 'منتشر در شبکه مردمی' : 'فقط دفتر',
                                                      style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 11.5, fontWeight: FontWeight.w800, color: Color(0xFF0F5B44)),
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
                                            color: const Color(0xFFFEF7E6),
                                            borderRadius: BorderRadius.circular(12),
                                            border: Border.all(color: const Color(0xFFF59E0B).withValues(alpha: 0.3)),
                                          ),
                                          child: Row(
                                            children: [
                                              const Icon(Icons.timeline_rounded, size: 18, color: Color(0xFFB45309)),
                                              const SizedBox(width: 6),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    const Text(
                                                      'وضعیت رسیدگی',
                                                      style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 10, color: Color(0xFFB45309)),
                                                    ),
                                                    Text(
                                                      _statusLabel(_suggestion?.status),
                                                      style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 11.5, fontWeight: FontWeight.w800, color: Color(0xFFB45309)),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 18),

                                  // تایم‌لاین رویدادهای واقعی از سرور
                                  Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(18),
                                      border: Border.all(color: const Color(0xFFE2E8F0)),
                                    ),
                                    child: _suggestion == null || _suggestion!.timeline.isEmpty
                                        ? const Center(
                                            child: Padding(
                                              padding: EdgeInsets.symmetric(vertical: 24),
                                              child: Text(
                                                'هنوز رویدادی در مسیر بررسی ثبت نشده است.',
                                                style: TextStyle(
                                                  fontFamily: 'Vazirmatn',
                                                  fontSize: 13,
                                                  color: Color(0xFF94A3B8),
                                                ),
                                              ),
                                            ),
                                          )
                                        : Column(
                                            children: [
                                              for (var i = 0; i < _suggestion!.timeline.length; i++) ...[
                                                _buildTimelineStep(
                                                  date: PersianDigits.toPersian(_suggestion!.timeline[i].date),
                                                  title: _suggestion!.timeline[i].title,
                                                  desc: _suggestion!.timeline[i].description,
                                                  isDone: _suggestion!.timeline[i].isDone,
                                                  isActive: i == _suggestion!.timeline.length - 1,
                                                  isLast: i == _suggestion!.timeline.length - 1,
                                                ),
                                              ],
                                            ],
                                          ),
                                  ),
                                  const SizedBox(height: 14),

                                  // پاسخ یا بیانیه رسمی دفتر نماینده
                                  if (_suggestion?.officialResponse != null && _suggestion!.officialResponse!.trim().isNotEmpty) ...[
                                    Container(
                                      padding: const EdgeInsets.all(16),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF0FDF4),
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(color: const Color(0xFF86EFAC)),
                                      ),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Text(
                                                effectiveOffice,
                                                style: const TextStyle(
                                                  fontFamily: 'Vazirmatn',
                                                  fontSize: 13.5,
                                                  fontWeight: FontWeight.w800,
                                                  color: Color(0xFF0F2925),
                                                ),
                                              ),
                                              const SizedBox(width: 4),
                                              const VerifiedSeal(size: 15),
                                              const Spacer(),
                                              if (_suggestion?.officialResponderName != null)
                                                Text(
                                                  _suggestion!.officialResponderName!,
                                                  style: const TextStyle(
                                                    fontFamily: 'Vazirmatn',
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w600,
                                                    color: Color(0xFF0F5B44),
                                                  ),
                                                ),
                                            ],
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            _suggestion!.officialResponse!,
                                            style: const TextStyle(
                                              fontFamily: 'Vazirmatn',
                                              fontSize: 12.5,
                                              color: Color(0xFF334155),
                                              height: 1.5,
                                            ),
                                          ),
                                          if (_suggestion?.officialResponseAt != null) ...[
                                            const SizedBox(height: 8),
                                            Text(
                                              'ثبت پاسخ: ${PersianDigits.toPersian(_suggestion!.officialResponseAt!)}',
                                              style: const TextStyle(
                                                fontFamily: 'Vazirmatn',
                                                fontSize: 10.5,
                                                color: Color(0xFF94A3B8),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                  ] else ...[
                                    Container(
                                      padding: const EdgeInsets.all(14),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF8FAFC),
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(color: const Color(0xFFE2E8F0)),
                                      ),
                                      child: const Row(
                                        children: [
                                          Icon(Icons.mark_email_read_outlined, size: 18, color: Color(0xFF64748B)),
                                          SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              'هنوز پاسخ رسمی از سوی دفتر نماینده برای این پیشنهاد ثبت نشده است.',
                                              style: TextStyle(
                                                fontFamily: 'Vazirmatn',
                                                fontSize: 12,
                                                color: Color(0xFF64748B),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                  ],

                                  // تذکر سلب مسئولیت
                                  const Row(
                                    children: [
                                      Icon(Icons.info_outline_rounded, size: 14, color: Color(0xFF64748B)),
                                      SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          'ارجاع یا بررسی به معنی پذیرش یا اجرای نهایی نیست.',
                                          style: TextStyle(
                                            fontFamily: 'Vazirmatn',
                                            fontSize: 11,
                                            color: Color(0xFF64748B),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),

                          // دکمه بازگشت
                          Container(
                            padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
                            ),
                            child: SizedBox(
                              width: double.infinity,
                              height: 48,
                              child: OutlinedButton.icon(
                                onPressed: () => Navigator.of(context).pop(),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: const Color(0xFF0F5B44),
                                  side: const BorderSide(color: Color(0xFF0F5B44), width: 1.2),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                ),
                                icon: const Icon(Icons.arrow_back_rounded, size: 18),
                                label: const Text(
                                  'بازگشت',
                                  style: TextStyle(
                                    fontFamily: 'Vazirmatn',
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
        ),
      ),
    );
  }

  Widget _buildTimelineStep({
    required String date,
    required String title,
    required String desc,
    required bool isDone,
    bool isActive = false,
    required bool isLast,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ستون تاریخ
        SizedBox(
          width: 70,
          child: Text(
            date,
            style: const TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Color(0xFF64748B),
            ),
          ),
        ),
        // نشانگر دات و خط اتصال
        Column(
          children: [
            Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isDone
                    ? const Color(0xFF0F5B44)
                    : (isActive ? const Color(0xFFE5A83B) : const Color(0xFFCBD5E1)),
                border: Border.all(
                  color: isActive ? const Color(0xFFFEF3C7) : Colors.white,
                  width: 2.5,
                ),
                boxShadow: isActive
                    ? [
                        BoxShadow(
                          color: const Color(0xFFE5A83B).withValues(alpha: 0.4),
                          blurRadius: 6,
                          spreadRadius: 2,
                        ),
                      ]
                    : null,
              ),
              child: isDone
                  ? const Icon(Icons.check, size: 10, color: Colors.white)
                  : null,
            ),
            if (!isLast)
              Container(
                width: 2,
                height: 48,
                color: const Color(0xFFE2E8F0),
              ),
          ],
        ),
        const SizedBox(width: 12),
        // عنوان و شرح
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: isActive ? const Color(0xFFB45309) : const Color(0xFF0F2925),
                  ),
                ),
                if (desc.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    desc,
                    style: const TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 12,
                      color: Color(0xFF64748B),
                      height: 1.4,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
