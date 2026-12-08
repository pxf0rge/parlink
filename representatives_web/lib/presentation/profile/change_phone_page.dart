import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:parlink_representatives_web/core/api/rep_auth_api.dart';
import 'package:parlink_representatives_web/core/theme/app_colors.dart';
import 'package:parlink_representatives_web/core/utils/persian_digits.dart';
import 'package:parlink_representatives_web/domain/store/mock_store.dart';
import 'package:parlink_representatives_web/presentation/profile/change_phone_otp_page.dart';

/// ورود شماره جدید برای تغییر شماره تماس (نیاز به تأیید OTP).
class ChangePhonePage extends StatefulWidget {
  const ChangePhonePage({super.key});

  @override
  State<ChangePhonePage> createState() => _ChangePhonePageState();
}

class _ChangePhonePageState extends State<ChangePhonePage> {
  final _controller = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _normalize(String raw) {
    var digits = toEnglishDigits(raw).replaceAll(RegExp(r'\D'), '');
    if (digits.startsWith('98') && digits.length == 12) {
      digits = '0${digits.substring(2)}';
    }
    if (digits.length == 10 && digits.startsWith('9')) {
      digits = '0$digits';
    }
    return digits;
  }

  Future<void> _submit() async {
    final phone = _normalize(_controller.text);
    if (!RegExp(r'^09\d{9}$').hasMatch(phone)) {
      _toast('شماره موبایل معتبر وارد کنید (09xxxxxxxxx).');
      return;
    }
    final current = MockStore.instance.representative.phone.replaceAll(
      RegExp(r'\D'),
      '',
    );
    if (phone == current) {
      _toast('شماره جدید با شماره فعلی یکسان است.');
      return;
    }

    setState(() => _loading = true);
    try {
      if (MockStore.remoteEnabled) {
        final ok = await RepAuthApi.sendChangePhoneOtp(phone);
        if (!ok) {
          if (mounted) _toast('ارسال کد تأیید ناموفق بود.');
          return;
        }
      }
      if (!mounted) return;
      final done = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => ChangePhoneOtpPage(phoneNumber: phone),
        ),
      );
      if (done == true && mounted) {
        Navigator.of(context).pop(true);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('تغییر شماره تماس'),
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'شماره موبایل جدید را وارد کنید. کد تأیید برای همان شماره ارسال می‌شود.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.7,
                  ),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _controller,
              keyboardType: TextInputType.phone,
              textDirection: TextDirection.ltr,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9۰-۹٠-٩+]')),
                LengthLimitingTextInputFormatter(13),
              ],
              decoration: InputDecoration(
                hintText: '09121234567',
                hintTextDirection: TextDirection.ltr,
                filled: true,
                fillColor: AppColors.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
              ),
              onSubmitted: (_) => _loading ? null : _submit(),
            ),
            const Spacer(),
            FilledButton(
              onPressed: _loading ? null : _submit,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                minimumSize: const Size.fromHeight(52),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: _loading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      'ارسال کد تأیید',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
