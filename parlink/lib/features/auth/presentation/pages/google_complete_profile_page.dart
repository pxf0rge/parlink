import 'package:flutter/material.dart';
import 'package:parlink/core/network/api_exception.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/widgets/glass_widgets.dart';
import 'package:parlink/features/auth/data/auth_repository.dart';
import 'package:parlink/features/auth/domain/models/auth_models.dart';
import 'package:parlink/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:parlink/features/auth/presentation/widgets/province_city_pickers.dart';
import 'package:parlink/features/splash/presentation/widgets/splash_background.dart';

/// Single-page Google registration: editable name + province/city.
class GoogleCompleteProfilePage extends StatefulWidget {
  const GoogleCompleteProfilePage({
    super.key,
    required this.registrationToken,
    this.prefill = const RegistrationPrefill(),
  });

  final String registrationToken;
  final RegistrationPrefill prefill;

  @override
  State<GoogleCompleteProfilePage> createState() =>
      _GoogleCompleteProfilePageState();
}

class _GoogleCompleteProfilePageState extends State<GoogleCompleteProfilePage> {
  final _auth = AuthRepository();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  CityOption? _selectedCity;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _firstNameController.text = widget.prefill.firstName;
    _lastNameController.text = widget.prefill.lastName;
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final firstName = _firstNameController.text.trim();
    final lastName = _lastNameController.text.trim();
    if (firstName.isEmpty || lastName.isEmpty) {
      _showError('نام و نام خانوادگی الزامی است.');
      return;
    }
    if (_selectedCity == null) {
      _showError('استان و شهر خود را انتخاب کنید.');
      return;
    }

    setState(() => _submitting = true);
    try {
      await _auth.completeGoogleRegistration(
        registrationToken: widget.registrationToken,
        firstName: firstName,
        lastName: lastName,
        cityId: _selectedCity!.id,
      );
      if (!mounted) return;
      Navigator.of(context).pushNamedAndRemoveUntil('/home', (_) => false);
    } on ApiException catch (error) {
      _showError(error.message);
    } on Exception catch (error) {
      _showError(error.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: parlinkAppBar(context, title: 'تکمیل اطلاعات'),
      body: Stack(
        fit: StackFit.expand,
        children: [
          const SplashBackground(),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: AuthGlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'خوش آمدید',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'نام خود را در صورت نیاز اصلاح کنید و استان و شهر محل سکونت را انتخاب کنید.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppColors.textSecondary,
                            height: 1.6,
                          ),
                    ),
                    if (widget.prefill.email != null &&
                        widget.prefill.email!.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(
                        widget.prefill.email!,
                        style: const TextStyle(color: AppColors.primaryDark),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.accent.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: AppColors.accent.withValues(alpha: 0.28),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.info_outline_rounded,
                            color: AppColors.accent,
                            size: 22,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'پس از ورود، از بخش تکمیل پروفایل شماره موبایل خود را ثبت و تأیید کنید.',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color: AppColors.textSecondary,
                                    height: 1.5,
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    TextField(
                      controller: _firstNameController,
                      decoration: _fieldDecoration('نام'),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _lastNameController,
                      decoration: _fieldDecoration('نام خانوادگی'),
                    ),
                    const SizedBox(height: 14),
                    ProvinceCityPickers(
                      onCityChanged: (city) =>
                          setState(() => _selectedCity = city),
                    ),
                    const SizedBox(height: 24),
                    AuthPrimaryButton(
                      label: 'ورود به پارلینک',
                      loading: _submitting,
                      onPressed: _submit,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _fieldDecoration(String label) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: AppColors.background,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
    );
  }
}
