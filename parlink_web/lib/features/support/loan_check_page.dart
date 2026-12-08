import 'package:flutter/material.dart';
import 'package:parlink_web/core/api.dart';
import 'package:parlink_web/core/theme.dart';
import 'package:parlink_web/core/utils.dart';

/// بررسی اعتباری و تطبیق برنامه‌های وام.
class LoanCheckPage extends StatefulWidget {
  const LoanCheckPage({super.key});

  @override
  State<LoanCheckPage> createState() => _LoanCheckPageState();
}

class _LoanCheckPageState extends State<LoanCheckPage> {
  final _incomeController = TextEditingController();
  final _activeLoansController = TextEditingController();
  bool _isRural = false;
  bool _repaidBefore = false;
  bool _busy = false;
  Map<String, dynamic>? _result;
  String? _error;

  @override
  void dispose() {
    _incomeController.dispose();
    _activeLoansController.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final data = await ApiClient().post(
        '/api/support/loan-check',
        body: {
          'activeLoans': parsePersianInt(_activeLoansController.text),
          'monthlyIncome': parsePersianInt(_incomeController.text),
          'isRuralResident': _isRural,
          'repaidLoanBefore': _repaidBefore,
        },
      );
      if (!mounted) return;
      setState(() {
        _result = data['check'] as Map<String, dynamic>? ?? const {};
        _busy = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _busy = false;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _error = 'بررسی ناموفق بود.';
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final programs = (_result?['eligiblePrograms'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('بررسی اعتباری و تطبیق وام')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        controller: _incomeController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'درآمد ماهانه (تومان)',
                          prefixIcon: Icon(Icons.payments_outlined, size: 20),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _activeLoansController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'تعداد وام‌های فعال',
                          prefixIcon: Icon(Icons.credit_score_outlined, size: 20),
                        ),
                      ),
                      const SizedBox(height: 6),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('ساکن روستا هستم'),
                        value: _isRural,
                        onChanged: (v) => setState(() => _isRural = v),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('وام قبلی را بازپرداخت کرده‌ام'),
                        value: _repaidBefore,
                        onChanged: (v) => setState(() => _repaidBefore = v),
                      ),
                      const SizedBox(height: 10),
                      FilledButton(
                        onPressed: _busy ? null : _check,
                        child: _busy
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Text('بررسی اعتبار'),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.moduleRose,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (_result != null) ...[
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              'رتبه اعتباری شما',
                              style: textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              toPersianNumber((_result!['creditScore'] as num?)?.toInt() ?? 0),
                              style: textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: AppColors.primaryDark,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        if (_result!['note']?.toString().isNotEmpty == true)
                          Text(
                            _result!['note'].toString(),
                            style: textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                              height: 1.6,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'برنامه‌های وام منطبق (${toPersianNumber(programs.length)})',
                  style: textTheme.titleSmall?.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                for (final p in programs)
                  Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p['title']?.toString() ?? '',
                            style: textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          if (p['org_name']?.toString().isNotEmpty == true) ...[
                            const SizedBox(height: 2),
                            Text(
                              p['org_name'].toString(),
                              style: textTheme.labelSmall?.copyWith(
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                          if (p['amount_label']?.toString().isNotEmpty == true) ...[
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.backgroundAccent,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                p['amount_label'].toString(),
                                style: textTheme.labelSmall?.copyWith(
                                  color: AppColors.primaryDark,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                          if (p['description']?.toString().isNotEmpty == true) ...[
                            const SizedBox(height: 8),
                            Text(
                              p['description'].toString(),
                              style: textTheme.bodySmall?.copyWith(
                                color: AppColors.textSecondary,
                                height: 1.6,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}