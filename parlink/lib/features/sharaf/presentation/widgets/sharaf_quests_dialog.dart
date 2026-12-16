import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/features/sharaf/data/repositories/sharaf_repository_impl.dart';
import 'package:parlink/features/sharaf/domain/repositories/sharaf_repository.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_badge_shelf_dialog.dart';

class SharafQuestsDialog extends StatefulWidget {
  final SharafRepository? repository;
  final VoidCallback? onQuestClaimed;

  const SharafQuestsDialog({
    super.key,
    this.repository,
    this.onQuestClaimed,
  });

  static Future<void> show(BuildContext context, {
    SharafRepository? repository,
    VoidCallback? onQuestClaimed,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SharafQuestsDialog(
        repository: repository,
        onQuestClaimed: onQuestClaimed,
      ),
    );
  }

  @override
  State<SharafQuestsDialog> createState() => _SharafQuestsDialogState();
}

class _SharafQuestsDialogState extends State<SharafQuestsDialog> {
  late final SharafRepository _repo;
  bool _isLoading = true;
  int _impactScore = 0;
  List<dynamic> _quests = [];
  List<dynamic> _badges = [];

  @override
  void initState() {
    super.initState();
    _repo = widget.repository ?? SharafRepositoryImpl();
    _loadStatus();
  }

  Future<void> _loadStatus() async {
    setState(() => _isLoading = true);
    try {
      final res = await _repo.getGamificationOverview();
      if (mounted) {
        setState(() {
          _impactScore = (res['impact_score'] is int) ? res['impact_score'] as int : 0;
          _quests = (res['quests'] is List) ? res['quests'] as List : [];
          _badges = (res['badges'] is List) ? res['badges'] as List : [];
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          // Fallback initial quests if offline/empty
          _quests = [
            {'id': 'quest_profile', 'title': 'تکمیل پروفایل تخصصی', 'points': 10, 'completed': true},
            {'id': 'quest_collaboration', 'title': 'پذیرش همراهی در کارگروه', 'points': 10, 'completed': true},
            {'id': 'quest_first_record', 'title': 'ثبت اولین پیشنهاد یا گزارش تخصصی', 'points': 20, 'completed': false},
            {'id': 'quest_revision', 'title': 'بازنگری بر اساس بازخورد داور', 'points': 10, 'completed': false},
            {'id': 'quest_packet', 'title' : 'تلفیق در بسته رسمی مجلس', 'points': 30, 'completed': false},
          ];
        });
      }
    }
  }

  Future<void> _claim(String questId) async {
    try {
      await _repo.claimQuest(questId);
      if (!mounted) return;
      widget.onQuestClaimed?.call();
      _loadStatus();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('امتیاز مأموریت با موفقیت به حساب شما افزوده شد! 🎉'),
          backgroundColor: Color(0xFF059669),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('امتیاز این مأموریت قبلاً دریافت شده یا هنوز تکمیل نشده است.'),
          backgroundColor: const Color(0xFFD97706),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Iconsax.medal_copy, color: Color(0xFFD97706), size: 22),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'مأموریت‌ها و ارتقای امتیاز اثرگذاری',
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      'مجموع امتیاز شما: $_impactScore امتیاز',
                      style: const TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFD97706),
                      ),
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  SharafBadgeShelfDialog.show(context, badges: _badges);
                },
                icon: const Icon(Iconsax.award_copy, size: 16, color: Color(0xFF4F46E5)),
                label: const Text(
                  'ویترین مدال‌ها',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF4F46E5),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_isLoading)
            const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()))
          else
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _quests.length,
              itemBuilder: (context, index) {
                final q = _quests[index] as Map<String, dynamic>;
                final title = q['title']?.toString() ?? '';
                final points = q['points'] ?? 10;
                final isCompleted = q['completed'] == true;
                final isClaimed = q['claimed'] == true;
                final questId = q['id']?.toString() ?? 'q_$index';

                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isCompleted ? const Color(0xFFF0FDF4) : const Color(0xFFF9FAFB),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isCompleted ? const Color(0xFFBBF7D0) : AppColors.border.withAlpha(100),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        isCompleted ? Iconsax.tick_circle_copy : Iconsax.record_copy,
                        size: 20,
                        color: isCompleted ? const Color(0xFF16A34A) : AppColors.textMuted,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          title,
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 12,
                            fontWeight: isCompleted ? FontWeight.w800 : FontWeight.w600,
                            color: isCompleted ? const Color(0xFF166534) : AppColors.textPrimary,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '+$points',
                          style: const TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFFB45309),
                          ),
                        ),
                      ),
                      if (isClaimed) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDCFCE7),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'دریافت‌شده ✓',
                            style: TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF166534),
                            ),
                          ),
                        ),
                      ] else if (isCompleted) ...[
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: () => _claim(questId),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFF16A34A),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'دریافت',
                              style: TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}
