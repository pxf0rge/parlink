import 'package:flutter/material.dart';
import 'package:parlink_web/core/api.dart';
import 'package:parlink_web/core/theme.dart';
import 'package:parlink_web/core/utils.dart';
import 'package:parlink_web/features/meetings/data/meetings_repository.dart';
import 'package:parlink_web/features/meetings/domain/meeting_models.dart';
import 'package:parlink_web/features/meetings/presentation/meeting_detail_page.dart';

class RequestMeetingWizardPage extends StatefulWidget {
  const RequestMeetingWizardPage({super.key});

  @override
  State<RequestMeetingWizardPage> createState() =>
      _RequestMeetingWizardPageState();
}

class _RequestMeetingWizardPageState extends State<RequestMeetingWizardPage> {
  final _repository = MeetingsRepository();
  final _api = ApiClient();
  final _formKey = GlobalKey<FormState>();
  final _subjectController = TextEditingController();
  final _noteController = TextEditingController();

  int _currentStep = 1; // 1: Method & Details, 2: Time Selection
  MeetingMethod _selectedMethod = MeetingMethod.inPerson;
  String _selectedDay = '';
  String _selectedSlot = '۱۰:۰۰ - ۱۱:۰۰';
  bool _submitting = false;

  List<String> _days = const [];

  final List<String> _slots = [
    '۰۹:۰۰ - ۱۰:۰۰',
    '۱۰:۰۰ - ۱۱:۰۰',
    '۱۱:۳۰ - ۱۲:۳۰',
    '۱۵:۰۰ - ۱۶:۰۰',
    '۱۶:۳۰ - ۱۷:۳۰',
  ];

  @override
  void initState() {
    super.initState();
    _days = _generateDaysFromDate(DateTime.now());
    if (_days.isNotEmpty) {
      _selectedDay = _days.first;
    }
    _fetchServerDate();
  }

  static List<String> _generateDaysFromDate(DateTime baseDate) {
    final list = <String>[];
    var current = baseDate.add(const Duration(days: 1));
    while (list.length < 5) {
      // Dart weekday: Friday is 5
      if (current.weekday != DateTime.friday) {
        list.add(formatJalaliDayLabel(current));
      }
      current = current.add(const Duration(days: 1));
    }
    return list;
  }

  Future<void> _fetchServerDate() async {
    try {
      final res = await _api.get('/api/server-time');
      final data = res['data'] as Map<String, dynamic>? ?? {};
      final iso = data['iso']?.toString() ?? data['date']?.toString();
      if (iso != null && iso.isNotEmpty) {
        final serverDt = DateTime.tryParse(iso);
        if (serverDt != null && mounted) {
          final updated = _generateDaysFromDate(serverDt);
          setState(() {
            _days = updated;
            if (!_days.contains(_selectedDay) && _days.isNotEmpty) {
              _selectedDay = _days.first;
            }
          });
        }
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _subjectController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _submitRequest() async {
    setState(() => _submitting = true);
    try {
      final meeting = await _repository.createRequest(
        method: _selectedMethod,
        subject: _subjectController.text.trim(),
        note: _noteController.text.trim(),
        preferredDay: _selectedDay,
        preferredSlot: _selectedSlot,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('درخواست ملاقات شما با موفقیت ثبت شد.'),
            backgroundColor: Color(0xFF00A898),
          ),
        );
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => MeetingDetailPage(
              meetingId: meeting.id,
              initialMeeting: meeting,
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('خطا در ثبت درخواست: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: Text(
            _currentStep == 1
                ? 'ثبت درخواست ملاقات (مرحله ۱ از ۲)'
                : 'انتخاب زمان و بازه (مرحله ۲ از ۲)',
          ),
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  // Step Indicator
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          height: 4,
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Container(
                          height: 4,
                          decoration: BoxDecoration(
                            color: _currentStep == 2
                                ? AppColors.primary
                                : AppColors.divider,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  if (_currentStep == 1) ...[
                    const Text(
                      'شیوه ملاقات را انتخاب کنید:',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildMethodSelector(
                      method: MeetingMethod.inPerson,
                      icon: Icons.location_on_outlined,
                      assetImage:
                          'assets/images/meetings/icon_meeting_in_person.png',
                    ),
                    const SizedBox(height: 10),
                    _buildMethodSelector(
                      method: MeetingMethod.phone,
                      icon: Icons.phone_in_talk_outlined,
                      assetImage:
                          'assets/images/meetings/icon_meeting_phone.png',
                    ),
                    const SizedBox(height: 10),
                    _buildMethodSelector(
                      method: MeetingMethod.online,
                      icon: Icons.videocam_outlined,
                      assetImage:
                          'assets/images/meetings/icon_meeting_online.png',
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'موضوع و جزئیات ملاقات:',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _subjectController,
                      decoration: const InputDecoration(
                        labelText: 'موضوع اصلی ملاقات *',
                        hintText: 'مثال: پیگیری احداث زیرگذر بلوار کشاورز',
                      ),
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) {
                          return 'لطفاً موضوع ملاقات را وارد کنید';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _noteController,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText: 'شرح مختصر و مستندات',
                        hintText:
                            'توضیح دهید خواسته شما چیست و قبلاً چه اقداماتی انجام داده‌اید...',
                      ),
                    ),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: () {
                        if (_formKey.currentState!.validate()) {
                          setState(() => _currentStep = 2);
                        }
                      },
                      child: const Text('مرحله بعد: تعیین زمان پیشنهادی'),
                    ),
                  ] else ...[
                    const Text(
                      'روزهای پیشنهادی جهت ملاقات:',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _days.map((day) {
                        final isSelected = _selectedDay == day;
                        return ChoiceChip(
                          label: Text(day),
                          selected: isSelected,
                          onSelected: (_) => setState(() => _selectedDay = day),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'بازه ساعتی مورد نظر شما:',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _slots.map((slot) {
                        final isSelected = _selectedSlot == slot;
                        return ChoiceChip(
                          label: Text(slot),
                          selected: isSelected,
                          onSelected: (_) =>
                              setState(() => _selectedSlot = slot),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 24),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(Icons.info_outline,
                                    size: 18, color: AppColors.primary),
                                SizedBox(width: 8),
                                Text(
                                  'خلاصه درخواست',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ],
                            ),
                            const Divider(height: 20),
                            Text(
                              'شیوه: ${_selectedMethod.label}',
                              style: const TextStyle(fontSize: 13),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'موضوع: ${_subjectController.text.trim()}',
                              style: const TextStyle(fontSize: 13),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'زمان پیشنهادی: $_selectedDay ساعت $_selectedSlot',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        OutlinedButton(
                          onPressed: () => setState(() => _currentStep = 1),
                          child: const Text('مرحله قبل'),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton(
                            onPressed: _submitting ? null : _submitRequest,
                            child: _submitting
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text('تأیید و ارسال به دفتر نماینده'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMethodSelector({
    required MeetingMethod method,
    required IconData icon,
    required String assetImage,
  }) {
    final isSelected = _selectedMethod == method;
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => setState(() => _selectedMethod = method),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary.withValues(alpha: 0.08)
              : AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
            width: isSelected ? 1.6 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.primary
                    : AppColors.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: isSelected ? Colors.white : AppColors.primary,
                size: 20,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    method.label,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14.5,
                      color: isSelected
                          ? AppColors.primaryDark
                          : AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    method.description,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Radio<MeetingMethod>(
              value: method,
              groupValue: _selectedMethod,
              activeColor: AppColors.primary,
              onChanged: (val) {
                if (val != null) setState(() => _selectedMethod = val);
              },
            ),
          ],
        ),
      ),
    );
  }
}
