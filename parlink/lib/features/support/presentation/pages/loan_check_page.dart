import 'package:flutter/material.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/widgets/glass_widgets.dart';
import 'package:parlink/features/support/data/support_store.dart';
import 'package:parlink/features/support/domain/support_models.dart';

/// «بررسی اعتباری و تطبیق وام» — فرم خوداظهاری، سپس رتبه اعتباری و
/// برنامه‌های وامِ منطبق (مثلاً «به شما وام مسکن روستایی تعلق می‌گیرد»).
class LoanCheckPage extends StatefulWidget {
  const LoanCheckPage({super.key});

  @override
  State<LoanCheckPage> createState() => _LoanCheckPageState();
}

class _LoanCheckPageState extends State<LoanCheckPage> {
  final _formKey = GlobalKey<FormState>();
  final _activeLoansController = TextEditingController(text: '0');
  final _incomeController = TextEditingController();
  final _ageController = TextEditingController();

  bool _isRural = false;
  bool _repaidBefore = false;
  bool _checking = false;

  LoanCheckResult? _result;

  @override
  void dispose() {
    _activeLoansController.dispose();
    _incomeController.dispose();
    _ageController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _checking = true);
    try {
      final result = await SupportStore.instance.loanCheck(
        activeLoans: int.tryParse(_activeLoansController.text.trim()) ?? 0,
        monthlyIncome: int.tryParse(_incomeController.text.trim().replaceAll(',', '')) ?? 0,
        isRuralResident: _isRural,
        repaidLoanBefore: _repaidBefore,
        age: int.tryParse(_ageController.text.trim()) ?? 0,
      );
      if (!mounted) return;
      setState(() => _result = result);
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: parlinkAppBar(context, title: 'بررسی اعتباری و تطبیق وام'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          SurfaceCard(
            padding: const EdgeInsets.all(16),
            radius: 18,
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'اطلاعات خوداظهاری',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'این اطلاعات فقط برای محاسبه اولیه رتبه اعتباری استفاده می‌شود.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.textMuted,
                        ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _activeLoansController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'تعداد وام‌های فعال فعلی',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) =>
                        (int.tryParse(value ?? '') ?? -1) < 0 ? 'عدد معتبر وارد کنید' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _incomeController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'درآمد ماهانه (تومان)',
                      hintText: 'مثلاً ۱۲۰۰۰۰۰۰',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _ageController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'سن',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('ساکن روستا یا شهر زیر ۲۵ هزار نفر هستم'),
                    value: _isRural,
                    onChanged: (value) => setState(() => _isRural = value),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('قبلاً وام گرفته‌ام و به‌موقع بازپرداخت کرده‌ام'),
                    value: _repaidBefore,
                    onChanged: (value) => setState(() => _repaidBefore = value),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: FilledButton.icon(
                      onPressed: _checking ? null : _submit,
                      icon: _checking
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.speed_rounded, size: 20),
                      label: const Text('بررسی کن'),
                      style: FilledButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (result != null) ...[
            const SizedBox(height: 16),
            _ResultCard(result: result),
          ],
        ],
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.result});

  final LoanCheckResult result;

  Color get _scoreColor {
    if (result.creditScore >= 700) return const Color(0xFF2E7D4F);
    if (result.creditScore >= 600) return AppColors.primary;
    if (result.creditScore >= 500) return const Color(0xFF9A6A00);
    return const Color(0xFFC62828);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SurfaceCard(
      padding: const EdgeInsets.all(16),
      radius: 18,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'رتبه اعتباری شما',
                      style: textTheme.labelMedium?.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          '${result.creditScore}',
                          style: textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: _scoreColor,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: _scoreColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            result.scoreLabel,
                            style: textTheme.labelSmall?.copyWith(
                              color: _scoreColor,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${result.activeLoans} وام فعال',
                    style: textTheme.labelMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  if (result.isRuralResident)
                    Text(
                      'ساکن روستا',
                      style: textTheme.labelMedium?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            result.note,
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 12),
          for (final program in result.eligiblePrograms) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.verified_rounded,
                        size: 18,
                        color: Color(0xFF2E7D4F),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          program.title,
                          style: textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${program.orgName} · ${program.amountLabel}',
                    style: textTheme.labelSmall?.copyWith(
                      color: AppColors.primaryDark,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (program.eligibilityNotes.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      program.eligibilityNotes,
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                        height: 1.5,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}
