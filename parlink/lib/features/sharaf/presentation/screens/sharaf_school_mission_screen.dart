import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:parlink/core/router/app_shell_nav.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/features/sharaf/data/repositories/sharaf_repository_impl.dart';
import 'package:parlink/features/sharaf/domain/repositories/sharaf_repository.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_mission_step_indicator.dart';

class SharafSchoolMissionScreen extends StatefulWidget {
  final SharafRepository? repository;

  const SharafSchoolMissionScreen({super.key, this.repository});

  @override
  State<SharafSchoolMissionScreen> createState() =>
      _SharafSchoolMissionScreenState();
}

class _SharafSchoolMissionScreenState extends State<SharafSchoolMissionScreen> {
  late final SharafRepository _repo;
  int _currentStage = 1;
  String _issueId = 'water';
  String? _selectedObservation;
  final _ideaController = TextEditingController();
  bool _isInitialLoading = true;
  bool _isSubmitting = false;
  String? _error;
  int _pointsReward = 10;

  List<Map<String, dynamic>> _observations = [];
  List<Map<String, dynamic>> _feedbacks = [];

  @override
  void initState() {
    super.initState();
    _repo = widget.repository ?? SharafRepositoryImpl();
    _fetchMission();
  }

  @override
  void dispose() {
    _ideaController.dispose();
    super.dispose();
  }

  Future<void> _fetchMission() async {
    setState(() {
      _isInitialLoading = true;
      _error = null;
    });
    try {
      final res = await _repo.getCurrentMission();
      final rawObs = res['available_observations'] as List<dynamic>? ?? const [];
      final rawFb = res['feedbacks'] as List<dynamic>? ?? const [];
      final savedObs = res['observation_choice']?.toString();
      final savedIdea = res['idea_text']?.toString();
      final rawReward = res['points_reward'];

      if (!mounted) return;
      setState(() {
        _observations = rawObs.whereType<Map<String, dynamic>>().toList();
        _feedbacks = rawFb.whereType<Map<String, dynamic>>().toList();
        if (res['issue_id'] != null) {
          _issueId = res['issue_id'].toString();
        }
        if (res['stage'] is int) {
          _currentStage = res['stage'] as int;
        }
        if (savedObs != null && savedObs.isNotEmpty) {
          _selectedObservation = savedObs;
        }
        if (savedIdea != null && savedIdea.isNotEmpty) {
          _ideaController.text = savedIdea;
        }
        if (rawReward is int) {
          _pointsReward = rawReward;
        }
        _isInitialLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isInitialLoading = false;
        _error = 'خطا در دریافت اطلاعات مأموریت از سرور: $e';
      });
    }
  }

  Future<void> _submitStage1() async {
    final choice = _selectedObservation;
    if (choice == null || choice.isEmpty) return;

    setState(() => _isSubmitting = true);
    try {
      await _repo.progressMission(
        1,
        data: {
          'issue_id': _issueId,
          'observation_choice': choice,
        },
      );
      if (!mounted) return;
      setState(() {
        _currentStage = 2;
        _isSubmitting = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('خطا در ثبت مشاهده: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> _submitStage2() async {
    final idea = _ideaController.text.trim();
    if (idea.length < 20) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'لطفاً راه‌حل ابتکاری خود را در حداقل ۲۰ کاراکتر شرح دهید.',
          ),
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final res = await _repo.progressMission(
        2,
        data: {
          'issue_id': _issueId,
          'observation_choice': _selectedObservation,
          'idea_text': idea,
        },
      );
      if (!mounted) return;
      setState(() {
        _currentStage = (res['stage'] is int) ? res['stage'] as int : 3;
        _isSubmitting = false;
      });
      AppShellNav.notifyProfileUpdated();
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('خطا در ارسال ایده: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'مأموریت پژوهشی حل مسئله دانش‌آموزی',
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.transparent,
      ),
      body: SafeArea(
        child: _isInitialLoading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Iconsax.danger_copy,
                        color: AppColors.error,
                        size: 40,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _error!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 12.5,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: _fetchMission,
                        child: const Text('تلاش مجدد'),
                      ),
                    ],
                  ),
                ),
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SharafMissionStepIndicator(currentStage: _currentStage),
                    const SizedBox(height: 20),
                    if (_currentStage == 1) _buildStage1(),
                    if (_currentStage == 2) _buildStage2(),
                    if (_currentStage == 3) _buildStage3(),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildStage1() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'گام ۱: انتخاب مشاهده میدانی',
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'کدام یک از موارد زیر را در محیط اطراف یا مدرسه خود بیشتر مشاهده کرده‌اید؟',
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 12,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 16),
        ..._observations.map((obs) {
          final title = obs['title']?.toString() ?? '';
          final desc = obs['description']?.toString() ?? '';
          final obsIssue = obs['issue_id']?.toString();
          final isSelected = _selectedObservation == title;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: InkWell(
              onTap: () => setState(() {
                _selectedObservation = title;
                if (obsIssue != null && obsIssue.isNotEmpty) {
                  _issueId = obsIssue;
                }
              }),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isSelected
                        ? const Color(0xFF8B5CF6)
                        : AppColors.border.withAlpha(140),
                    width: isSelected ? 2 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      isSelected ? Iconsax.tick_circle_copy : Iconsax.eye_copy,
                      color: isSelected
                          ? const Color(0xFF8B5CF6)
                          : AppColors.textMuted,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 12,
                              fontWeight: isSelected
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                              color: isSelected
                                  ? const Color(0xFF6D28D9)
                                  : AppColors.textPrimary,
                            ),
                          ),
                          if (desc.isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Text(
                              desc,
                              style: const TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 10.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: (_selectedObservation == null || _isSubmitting)
                ? null
                : _submitStage1,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF8B5CF6),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: _isSubmitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : const Text(
                    'ثبت مشاهده و ورود به گام بعدی',
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildStage2() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'گام ۲: تدوین ایده و راه‌حل خلاق',
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFF5F3FF),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFDDD6FE)),
          ),
          child: Row(
            children: [
              const Icon(
                Iconsax.info_circle_copy,
                size: 18,
                color: Color(0xFF7C3AED),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'مشاهده انتخابی: $_selectedObservation',
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 11,
                    color: Color(0xFF5B21B6),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _ideaController,
          maxLines: 5,
          decoration: InputDecoration(
            labelText: 'ایده شما برای کاهش یا حل این مسئله چیست؟ *',
            hintText: 'راهکار فناورانه، فرهنگی، کاهش مصرف یا پایش خودکار...',
            alignLabelWithHint: true,
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _isSubmitting ? null : _submitStage2,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF8B5CF6),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: _isSubmitting
                ? const CircularProgressIndicator(color: Colors.white)
                : const Text(
                    'ارسال ایده برای مربی کارگروه',
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildStage3() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFEDE9FE), Color(0xFFDDD6FE)],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFC4B5FD)),
          ),
          child: Column(
            children: [
              const Icon(
                Iconsax.award_copy,
                size: 54,
                color: Color(0xFF7C3AED),
              ),
              const SizedBox(height: 12),
              const Text(
                'مأموریت شما با موفقیت ثبت شد',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF4C1D95),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '+$_pointsReward امتیاز اثرگذاری و نشان «دیده‌بان شفافیت» برای این مأموریت در نظر گرفته شده است.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 12,
                  color: Color(0xFF5B21B6),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (_ideaController.text.trim().isNotEmpty) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border.withAlpha(140)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'ایده ثبت‌شده شما:',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _ideaController.text.trim(),
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 12,
                    height: 1.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border.withAlpha(140)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(
                    Iconsax.teacher_copy,
                    size: 20,
                    color: AppColors.primaryDark,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'بازخورد مربی کارگروه نخبگی:',
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (_feedbacks.isEmpty)
                const Text(
                  'ایده شما برای بررسی به مربی کارگروه ارسال شده و پس از ارزیابی در همین بخش نمایش داده می‌شود.',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 12,
                    height: 1.6,
                    color: AppColors.textSecondary,
                  ),
                )
              else
                for (final fb in _feedbacks)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      fb['feedback_text']?.toString() ?? '',
                      style: const TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 12,
                        height: 1.6,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
            ],
          ),
        ),
      ],
    );
  }
}
