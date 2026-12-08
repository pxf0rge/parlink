import 'package:flutter/material.dart';
import 'package:parlink/features/people_network/domain/people_dialogue_models.dart';

/// باتم‌شیت فیلتر حوزه و موضوع مطابق اسکرین‌شات «فیلتر کردن حوزه و موضوع.webp»
class DistrictTopicFilterSheet extends StatefulWidget {
  const DistrictTopicFilterSheet({
    this.initialProvince = 'تهران',
    this.initialDistrict = 'همهٔ حوزه‌ها',
    this.initialTopicId,
    this.topics = const [],
    super.key,
  });

  final String initialProvince;
  final String initialDistrict;
  final int? initialTopicId;
  final List<PeopleTopic> topics;

  static Future<Map<String, dynamic>?> show(
    BuildContext context, {
    String initialDistrict = 'همهٔ حوزه‌ها',
    int? initialTopicId,
    List<PeopleTopic> topics = const [],
  }) {
    return showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DistrictTopicFilterSheet(
        initialDistrict: initialDistrict,
        initialTopicId: initialTopicId,
        topics: topics,
      ),
    );
  }

  @override
  State<DistrictTopicFilterSheet> createState() => _DistrictTopicFilterSheetState();
}

class _DistrictTopicFilterSheetState extends State<DistrictTopicFilterSheet> {
  late String _selectedProvince;
  late String _selectedDistrict;
  int? _selectedTopicId;
  bool _followTopic = false;

  List<({int? id, String label})> get _topicChoices => [
        (id: null, label: 'همهٔ موضوع‌ها'),
        for (final t in widget.topics) (id: t.id, label: t.title),
      ];

  @override
  void initState() {
    super.initState();
    _selectedProvince = widget.initialProvince;
    _selectedDistrict = widget.initialDistrict;
    _selectedTopicId = widget.initialTopicId;
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: EdgeInsets.fromLTRB(20, 14, 20, MediaQuery.of(context).viewInsets.bottom + 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // دستگیره شیت
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD6E4DE),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // بنر هدر
              Row(
                children: [
                  Image.asset(
                    'assets/images/people_network/icon_compass.png',
                    width: 44,
                    height: 44,
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => const Icon(
                      Icons.explore_outlined,
                      size: 40,
                      color: Color(0xFF005944),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'کدام گفتگوها را ببینید؟',
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF1A332B),
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'حوزه و موضوع دلخواه‌تان را انتخاب کنید.',
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 12,
                            color: Color(0xFF6E857C),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // فیلد انتخاب استان
              const Text(
                'استان',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1A332B),
                ),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF9FBFA),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFD6E4DE)),
                ),
                child: Row(
                  children: [
                    Text(
                      _selectedProvince,
                      style: const TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1A332B),
                      ),
                    ),
                    const Spacer(),
                    const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF6E857C)),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // فیلد انتخاب حوزه
              const Text(
                'حوزه',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1A332B),
                ),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF9FBFA),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFD6E4DE)),
                ),
                child: Row(
                  children: [
                    Text(
                      _selectedDistrict,
                      style: const TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1A332B),
                      ),
                    ),
                    const Spacer(),
                    const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF6E857C)),
                  ],
                ),
              ),
              const SizedBox(height: 10),

              // دکمه موقعیت مکانی
              TextButton.icon(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('موقعیت مکانی شما بررسی و حوزه تعیین شد.')),
                  );
                },
                icon: const Icon(Icons.my_location_rounded, size: 16, color: Color(0xFF005944)),
                label: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'پیدا کردن حوزه با موقعیت من',
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF005944),
                      ),
                    ),
                    Text(
                      'استفاده از موقعیت اختیاری است.',
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 10.5,
                        color: Color(0xFF6E857C),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // شبکه موضوعات
              const Text(
                'موضوع گفتگو',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF1A332B),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _topicChoices.map((t) {
                  final selected = _selectedTopicId == t.id;
                  return InkWell(
                    onTap: () => setState(() => _selectedTopicId = t.id),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: selected ? const Color(0xFFE3F5EE) : const Color(0xFFF9FBFA),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: selected ? const Color(0xFF005944) : const Color(0xFFD6E4DE),
                          width: selected ? 1.5 : 1,
                        ),
                      ),
                      child: Text(
                        t.label,
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 12.5,
                          fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                          color: selected ? const Color(0xFF005944) : const Color(0xFF1A332B),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),

              // سوییچ دنبال کردن موضوع
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF9FBFA),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE6EEEA)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'دنبال کردن این موضوع',
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF1A332B),
                          ),
                        ),
                        Text(
                          'گفتگوهای تازه را در دنبال‌شده‌ها ببینید.',
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 11,
                            color: Color(0xFF6E857C),
                          ),
                        ),
                      ],
                    ),
                    Switch(
                      value: _followTopic,
                      activeColor: const Color(0xFF005944),
                      onChanged: (val) => setState(() => _followTopic = val),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // دکمه نمایش گفتگوها
              SizedBox(
                height: 50,
                child: FilledButton(
                  onPressed: () {
                    Navigator.of(context).pop({
                      'province': _selectedProvince,
                      'district': _selectedDistrict,
                      'topicId': _selectedTopicId,
                      'follow': _followTopic,
                    });
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF005944),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text(
                    'نمایش گفتگوها',
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
