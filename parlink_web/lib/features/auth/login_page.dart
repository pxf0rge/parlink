import 'package:parlink_representatives_web/presentation/auth/login_page.dart' as rep_auth;
import 'package:flutter/material.dart';
import 'package:parlink_web/core/api.dart';
import 'package:parlink_web/core/theme.dart';

/// صفحه ورود با کد یک‌بارمصرف (پیامک) — مناسب دسکتاپ، تبلت و موبایل.
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

enum _AuthStep { phone, code, register }

class _LoginPageState extends State<LoginPage> {
  final _api = ApiClient();
  final _phoneController = TextEditingController();
  final _codeController = TextEditingController();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();

  static const String _kPhoneErrorMessage =
      'شماره تلفن وارد شده معتبر نمی باشد، لطفا با فرمت 09xxxxxxxxx وارد کنید.';

  _AuthStep _step = _AuthStep.phone;
  bool _busy = false;
  String? _error;
  String? _phoneError;
  String? _registrationToken;

  List<Map<String, dynamic>> _provinces = [];
  List<Map<String, dynamic>> _cities = [];
  Map<String, dynamic>? _selectedProvince;
  Map<String, dynamic>? _selectedCity;

  @override
  void dispose() {
    _phoneController.dispose();
    _codeController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    super.dispose();
  }

  String _normalizePhone(String input) {
    var text = input.trim();
    const persian = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
    const arabic = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    for (int i = 0; i < 10; i++) {
      text = text.replaceAll(persian[i], '$i');
      text = text.replaceAll(arabic[i], '$i');
    }
    return text.replaceAll(RegExp(r'\D'), '');
  }

  String get _phone => _normalizePhone(_phoneController.text);

  bool _isValidIranPhone(String phone) {
    return RegExp(r'^09\d{9}$').hasMatch(phone);
  }

  Future<void> _sendOtp() async {
    final phone = _phone;
    if (!_isValidIranPhone(phone)) {
      setState(() {
        _phoneError = _kPhoneErrorMessage;
        _error = null;
      });
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _phoneError = null;
    });
    try {
      await _api.post(
        '/api/auth/otp/send',
        body: {'phoneNumber': phone, 'purpose': 'login'},
        skipAuth: true,
      );
      setState(() {
        _step = _AuthStep.code;
        _busy = false;
      });
    } on ApiException catch (e) {
      if (e.code == 'VALIDATION_FAILED' ||
          e.statusCode == 422 ||
          e.message.toLowerCase().contains('validation failed')) {
        setState(() {
          _phoneError = _kPhoneErrorMessage;
          _busy = false;
        });
      } else {
        setState(() {
          _error = e.message;
          _busy = false;
        });
      }
    } on Object {
      setState(() {
        _error = 'ارسال کد ناموفق بود.';
        _busy = false;
      });
    }
  }

  Future<void> _verifyOtp() async {
    if (_codeController.text.trim().isEmpty) {
      setState(() => _error = 'کد را وارد کنید.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final data = await _api.post(
        '/api/auth/otp/verify',
        body: {
          'phoneNumber': _phone,
          'code': _codeController.text.trim(),
          'purpose': 'login',
        },
        skipAuth: true,
      );
      if (data['needsRegistration'] == true) {
        _registrationToken = data['registrationToken'] as String?;
        await _loadProvinces();
        if (!mounted) return;
        setState(() {
          _step = _AuthStep.register;
          _busy = false;
        });
        return;
      }
      final user = data['user'] as Map<String, dynamic>? ?? {};
      await _saveSession(data, user);
      if (!mounted) return;
      _goHome();
    } on ApiException catch (e) {
      setState(() {
        _error = e.message;
        _busy = false;
      });
    } on Object {
      setState(() {
        _error = 'ورود ناموفق بود.';
        _busy = false;
      });
    }
  }

  Future<void> _saveSession(
    Map<String, dynamic> data,
    Map<String, dynamic> user,
  ) async {
    await SessionStorage().saveSession(
      accessToken: data['accessToken'] as String,
      refreshToken: data['refreshToken'] as String,
      user: user,
    );
  }

  void _goHome() {
    Navigator.of(context).pushNamedAndRemoveUntil('/home', (_) => false);
  }

  Future<void> _loadProvinces() async {
    try {
      final data = await _api.get('/api/provinces', skipAuth: true);
      final list = (data['provinces'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .toList();
      if (mounted) setState(() => _provinces = list);
    } on Object {
      // بدون استان هم می‌توان ادامه داد.
    }
  }

  Future<void> _onProvinceSelected(Map<String, dynamic>? province) async {
    setState(() {
      _selectedProvince = province;
      _selectedCity = null;
      _cities = [];
    });
    if (province == null) return;
    try {
      final data = await _api.get(
        '/api/cities?provinceId=${province['id']}',
        skipAuth: true,
      );
      if (!mounted) return;
      setState(() {
        _cities = (data['cities'] as List<dynamic>? ?? [])
            .whereType<Map<String, dynamic>>()
            .toList();
      });
    } on Object {
      // آفلاین.
    }
  }

  Future<void> _completeRegistration() async {
    final firstName = _firstNameController.text.trim();
    final lastName = _lastNameController.text.trim();
    if (firstName.isEmpty || lastName.isEmpty) {
      setState(() => _error = 'نام و نام خانوادگی را وارد کنید.');
      return;
    }
    if (_selectedCity == null) {
      setState(() => _error = 'شهر خود را انتخاب کنید.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final data = await _api.post(
        '/api/auth/register/complete',
        body: {
          'registrationToken': _registrationToken,
          'firstName': firstName,
          'lastName': lastName,
          'cityId': _selectedCity!['id'],
        },
        skipAuth: true,
      );
      final user = data['user'] as Map<String, dynamic>? ?? {};
      await _saveSession(data, user);
      if (!mounted) return;
      _goHome();
    } on ApiException catch (e) {
      setState(() {
        _error = e.message;
        _busy = false;
      });
    } on Object {
      setState(() {
        _error = 'ثبت‌نام ناموفق بود.';
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: _buildCard(context),
          ),
        ),
      ),
    );
  }

  Widget _buildCard(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: AppColors.brandGradient),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: const Icon(
                  Icons.hub_rounded,
                  color: Colors.white,
                  size: 38,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'پارلینک',
              textAlign: TextAlign.center,
              style: textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _step == _AuthStep.phone
                  ? 'با شماره موبایل وارد شوید'
                  : _step == _AuthStep.code
                      ? 'کد تأیید را وارد کنید'
                      : 'تکمیل ثبت‌نام',
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 24),
            if (_step == _AuthStep.phone) _buildPhoneStep(context),
            if (_step == _AuthStep.code) _buildCodeStep(context),
            if (_step == _AuthStep.register) _buildRegisterStep(context),
            if (_error != null) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.moduleRose.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.moduleRose,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPhoneStep(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _phoneController,
          keyboardType: TextInputType.phone,
          textDirection: TextDirection.ltr,
          textAlign: TextAlign.center,
          decoration: InputDecoration(
            hintText: '۰۹۱۲۳۴۵۶۷۸۹',
            prefixIcon: const Icon(Icons.phone_iphone_rounded, size: 20),
            errorText: _phoneError,
            errorMaxLines: 3,
            errorStyle: const TextStyle(
              color: AppColors.moduleRose,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          onChanged: (_) {
            if (_phoneError != null) setState(() => _phoneError = null);
          },
          onSubmitted: (_) => _busy ? null : _sendOtp(),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _busy ? null : _sendOtp,
          child: _busy
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('ارسال کد تأیید'),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            const Expanded(child: Divider()),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                'یا',
                style: TextStyle(color: AppColors.textMuted, fontSize: 13),
              ),
            ),
            const Expanded(child: Divider()),
          ],
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const rep_auth.LoginPage(),
              ),
            );
          },
          icon: const Icon(Icons.badge_outlined, size: 20),
          label: const Text('ورود متخصصان (نمایندگان و مسئولان دفاتر)'),
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCodeStep(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _codeController,
          keyboardType: TextInputType.number,
          textDirection: TextDirection.ltr,
          textAlign: TextAlign.center,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'کد ۵ رقمی',
            prefixIcon: Icon(Icons.password_rounded, size: 20),
          ),
          onSubmitted: (_) => _busy ? null : _verifyOtp(),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _busy ? null : _verifyOtp,
          child: _busy
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('ورود'),
        ),
        TextButton(
          onPressed: _busy
              ? null
              : () => setState(() {
                    _step = _AuthStep.phone;
                    _error = null;
                  }),
          child: const Text('تغییر شماره'),
        ),
      ],
    );
  }

  Widget _buildRegisterStep(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _firstNameController,
          decoration: const InputDecoration(
            labelText: 'نام',
            prefixIcon: Icon(Icons.person_outline_rounded, size: 20),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _lastNameController,
          decoration: const InputDecoration(
            labelText: 'نام خانوادگی',
            prefixIcon: Icon(Icons.person_outline_rounded, size: 20),
          ),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<Map<String, dynamic>>(
          initialValue: _selectedProvince,
          hint: const Text('استان'),
          items: [
            for (final p in _provinces)
              DropdownMenuItem(
                value: p,
                child: Text(p['name']?.toString() ?? ''),
              ),
          ],
          onChanged: (p) => _onProvinceSelected(p),
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.map_outlined, size: 20),
          ),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<Map<String, dynamic>>(
          initialValue: _selectedCity,
          hint: const Text('شهر'),
          items: [
            for (final c in _cities)
              DropdownMenuItem(
                value: c,
                child: Text(c['name']?.toString() ?? ''),
              ),
          ],
          onChanged: _selectedProvince == null
              ? null
              : (c) => setState(() => _selectedCity = c),
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.location_city_outlined, size: 20),
          ),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _busy ? null : _completeRegistration,
          child: _busy
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('ثبت‌نام و ورود'),
        ),
      ],
    );
  }
}