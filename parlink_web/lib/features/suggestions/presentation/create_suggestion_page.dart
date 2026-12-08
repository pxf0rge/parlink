import 'package:flutter/material.dart';
import 'package:parlink_web/core/api.dart';
import 'package:parlink_web/core/theme.dart';
import 'package:parlink_web/features/suggestions/data/suggestions_repository.dart';
import 'package:parlink_web/features/suggestions/domain/suggestion_models.dart';
import 'package:parlink_web/features/suggestions/presentation/suggestion_receipt_page.dart';

class CreateSuggestionWebPage extends StatefulWidget {
  const CreateSuggestionWebPage({super.key});

  @override
  State<CreateSuggestionWebPage> createState() => _CreateSuggestionWebPageState();
}

class _CreateSuggestionWebPageState extends State<CreateSuggestionWebPage> {
  final _repo = SuggestionsRepository();
  int _currentStep = 1; // 1: نوع پیشنهاد, 2: متن و جزئیات, 3: مقصد و حریم

  // Step 1: نوع پیشنهاد
  SuggestionType _type = SuggestionType.publicServiceImprovement;

  // Step 2: متن
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final _domainController = TextEditingController();
  final List<String> _domains = [];

  // Step 3: مقصد و حریم
  LocationScope _scope = LocationScope.city;
  List<Map<String, dynamic>> _provinces = [];
  List<Map<String, dynamic>> _cities = [];
  int? _selectedProvinceId;
  int? _selectedCityId;
  String _cityName = 'تهران';
  bool _publishToPeopleNetwork = true;

  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadProvinces();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _domainController.dispose();
    super.dispose();
  }

  Future<void> _loadProvinces() async {
    final list = await _repo.fetchProvinces();
    if (mounted) {
      setState(() {
        _provinces = list;
        if (_provinces.isNotEmpty) {
          _selectedProvinceId = int.tryParse('${_provinces.first['id']}');
          _loadCities(_selectedProvinceId!);
        }
      });
    }
  }

  Future<void> _loadCities(int provinceId) async {
    final list = await _repo.fetchCities(provinceId);
    if (mounted) {
      setState(() {
        _cities = list;
        if (_cities.isNotEmpty) {
          _selectedCityId = int.tryParse('${_cities.first['id']}');
          _cityName = _cities.first['name']?.toString() ?? 'تهران';
        }
      });
    }
  }

  void _addDomain() {
    final val = _domainController.text.trim();
    if (val.isNotEmpty && !_domains.contains(val)) {
      setState(() {
        _domains.add(val);
        _domainController.clear();
      });
    }
  }

  Future<void> _submit() async {
    final title = _titleController.text.trim();
    final desc = _descController.text.trim();

    if (title.isEmpty) {
      setState(() => _error = 'لطفاً عنوان پیشنهاد را وارد کنید.');
      return;
    }
    if (desc.isEmpty) {
      setState(() => _error = 'لطفاً شرح کامل پیشنهاد را وارد کنید.');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final req = SuggestionCreateRequest(
        suggestionType: _type,
        locationScope: _scope,
        location: SuggestionLocation(
          cityId: _selectedCityId?.toString(),
          cityName: _cityName,
        ),
        title: title,
        description: desc,
        publishToPeopleNetwork: _publishToPeopleNetwork,
        relatedDomains: _domains,
      );

      final created = await _repo.create(req);
      if (!mounted) return;

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => SuggestionReceiptPage(
            suggestionCode: created.id.isNotEmpty ? created.id : '۱۴۰۴۰۱',
            title: created.title,
            targetOffice: 'دفتر نماینده حوزه انتخابیه و کارگروه مشورتی',
          ),
        ),
      );
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = 'خطا در ثبت پیشنهاد: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('ثبت پیشنهاد جدید'),
        centerTitle: true,
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 1,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildStepHeader(),
                const SizedBox(height: 20),
                if (_error != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEE2E2),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFF87171)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.error_outline_rounded, color: Color(0xFFDC2626)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(_error!, style: const TextStyle(color: Color(0xFF991B1B), fontSize: 13)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                Card(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: switch (_currentStep) {
                      1 => _buildStep1Type(),
                      2 => _buildStep2Content(),
                      3 => _buildStep3Destination(),
                      _ => const SizedBox.shrink(),
                    },
                  ),
                ),
                const SizedBox(height: 24),
                _buildActionButtons(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStepHeader() {
    return Row(
      children: [
        _stepIndicator(1, 'نوع پیشنهاد'),
        _stepDivider(1),
        _stepIndicator(2, 'متن و شرح'),
        _stepDivider(2),
        _stepIndicator(3, 'مقصد و حریم'),
      ],
    );
  }

  Widget _stepIndicator(int step, String label) {
    final active = _currentStep == step;
    final done = _currentStep > step;
    return Expanded(
      child: Column(
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: done
                ? AppColors.moduleGreen
                : active
                    ? AppColors.primary
                    : const Color(0xFFCBD5E1),
            child: done
                ? const Icon(Icons.check, size: 16, color: Colors.white)
                : Text('$step', style: const TextStyle(fontSize: 13, color: Colors.white, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: active ? FontWeight.bold : FontWeight.normal,
              color: active ? AppColors.primary : const Color(0xFF64748B),
            ),
          ),
        ],
      ),
    );
  }

  Widget _stepDivider(int afterStep) {
    final done = _currentStep > afterStep;
    return Container(
      width: 40,
      height: 2,
      margin: const EdgeInsets.only(bottom: 20),
      color: done ? AppColors.moduleGreen : const Color(0xFFE2E8F0),
    );
  }

  Widget _buildStep1Type() {
    final types = [
      (SuggestionType.newLaw, 'پیشنهاد قانون جدید', 'تدوین پیش‌نویس قانون برای نیازهای نوظهور جامعه', Icons.add_circle_outline_rounded),
      (SuggestionType.amendLaw, 'اصلاح قانون موجود', 'اصلاح تبصره‌ها، ابهام‌زدایی یا به‌روزرسانی قوانین فعلی', Icons.edit_note_rounded),
      (SuggestionType.repealLaw, 'لغو قانون دست‌وپاگیر', 'حذف قوانین موازی یا مقررات زائد مخل کسب‌وکار', Icons.remove_circle_outline_rounded),
      (SuggestionType.publicServiceImprovement, 'بهبود خدمات عمومی', 'ارتقای کیفیت خدمات شهری، درمانی، آموزشی یا اداری', Icons.domain_rounded),
      (SuggestionType.problemAndSolution, 'طرح مسئله و راهکار', 'طرح یک چالش منطقه‌ای همراه با راهکار عملیاتی', Icons.lightbulb_outline_rounded),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'مرحله ۱ از ۳: انتخاب نوع پیشنهاد',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
        ),
        const SizedBox(height: 8),
        const Text(
          'نوع مناسب پیشنهاد خود را انتخاب نمایید تا به کارگروه تخصصی مرتبط ارجاع شود.',
          style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
        ),
        const SizedBox(height: 20),
        ...types.map((t) {
          final selected = _type == t.$1;
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: selected ? AppColors.backgroundAccent : Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected ? AppColors.primary : const Color(0xFFE2E8F0),
                width: selected ? 2 : 1,
              ),
            ),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              leading: Icon(t.$4, color: selected ? AppColors.primary : const Color(0xFF64748B), size: 28),
              title: Text(t.$2, style: TextStyle(fontWeight: FontWeight.bold, color: selected ? AppColors.primaryDark : const Color(0xFF1E293B))),
              subtitle: Text(t.$3, style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
              trailing: Radio<SuggestionType>(
                value: t.$1,
                groupValue: _type,
                activeColor: AppColors.primary,
                onChanged: (v) => setState(() => _type = v!),
              ),
              onTap: () => setState(() => _type = t.$1),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildStep2Content() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'مرحله ۲ از ۳: عنوان و متن پیشنهاد',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
        ),
        const SizedBox(height: 8),
        const Text(
          'عنوان واضح و شرح شفاف به بررسی سریع‌تر پیشنهاد شما توسط نمایندگان کمک می‌کند.',
          style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
        ),
        const SizedBox(height: 20),
        TextField(
          controller: _titleController,
          decoration: InputDecoration(
            labelText: 'عنوان پیشنهاد *',
            hintText: 'مثال: تسریع در صدور مجوزهای مشاغل خانگی در مناطق کم‌برخوردار',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _descController,
          maxLines: 6,
          decoration: InputDecoration(
            labelText: 'شرح کامل پیشنهاد و راهکار *',
            hintText: 'جزئیات مشکل، مستندات قانونی در صورت وجود، و راهکار پیشنهادی خود را توضیح دهید...',
            alignLabelWithHint: true,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _domainController,
                onSubmitted: (_) => _addDomain(),
                decoration: InputDecoration(
                  labelText: 'برچسب موضوعی (اختیاری)',
                  hintText: 'مثال: اشتغال، بهداشت، مسکن',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton(
              onPressed: _addDomain,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('افزودن'),
            ),
          ],
        ),
        if (_domains.isNotEmpty) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: _domains
                .map(
                  (d) => Chip(
                    label: Text(d, style: const TextStyle(fontSize: 12)),
                    deleteIcon: const Icon(Icons.close, size: 16),
                    onDeleted: () => setState(() => _domains.remove(d)),
                    backgroundColor: AppColors.backgroundAccent,
                  ),
                )
                .toList(),
          ),
        ],
      ],
    );
  }

  Widget _buildStep3Destination() {
    final scopes = [
      (LocationScope.country, 'کشوری (مجلس شورای اسلامی)', 'شامل کلیه قوانین و سیاست‌های سراسری کشور'),
      (LocationScope.city, 'شهری و حوزه انتخابیه', 'مربوط به شهر و حوزه انتخابیه نماینده'),
      (LocationScope.region, 'منطقه‌ای', 'مربوط به بخش یا منطقه مشخصی از شهر'),
      (LocationScope.neighborhood, 'محله‌ای', 'مربوط به یک محله خاص'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'مرحله ۳ از ۳: مقصد و حریم خصوصی',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
        ),
        const SizedBox(height: 8),
        const Text(
          'گستره مکانی و مقصد پیشنهاد را تعیین کنید.',
          style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
        ),
        const SizedBox(height: 20),
        const Text('گستره مکانی پیشنهاد:', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        ...scopes.map((s) {
          final selected = _scope == s.$1;
          return RadioListTile<LocationScope>(
            value: s.$1,
            groupValue: _scope,
            activeColor: AppColors.primary,
            title: Text(s.$2, style: TextStyle(fontWeight: selected ? FontWeight.bold : FontWeight.normal)),
            subtitle: Text(s.$3, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
            onChanged: (v) => setState(() => _scope = v!),
          );
        }),
        const Divider(height: 30),
        if (_scope != LocationScope.country) ...[
          const Text('انتخاب استان و شهر:', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<int>(
                  value: _selectedProvinceId,
                  decoration: InputDecoration(
                    labelText: 'استان',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  items: _provinces
                      .map((p) => DropdownMenuItem<int>(
                            value: int.tryParse('${p['id']}'),
                            child: Text(p['name']?.toString() ?? ''),
                          ))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() => _selectedProvinceId = val);
                      _loadCities(val);
                    }
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<int>(
                  value: _selectedCityId,
                  decoration: InputDecoration(
                    labelText: 'شهر',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  items: _cities
                      .map((c) => DropdownMenuItem<int>(
                            value: int.tryParse('${c['id']}'),
                            child: Text(c['name']?.toString() ?? ''),
                          ))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) {
                      final city = _cities.firstWhere((c) => int.tryParse('${c['id']}') == val, orElse: () => {});
                      setState(() {
                        _selectedCityId = val;
                        _cityName = city['name']?.toString() ?? 'تهران';
                      });
                    }
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
        ],
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            children: [
              Switch(
                value: _publishToPeopleNetwork,
                activeColor: AppColors.primary,
                onChanged: (v) => setState(() => _publishToPeopleNetwork = v),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('انتشار در شبکه مردمی پارلینک', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    Text(
                      'سایر شهروندان می‌توانند پیشنهاد شما را دیده و از آن حمایت کنند تا در اولویت بررسی نماینده قرار گیرد.',
                      style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActionButtons() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        if (_currentStep > 1)
          OutlinedButton(
            onPressed: _loading ? null : () => setState(() => _currentStep--),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('مرحله قبل'),
          )
        else
          const SizedBox.shrink(),
        ElevatedButton(
          onPressed: _loading
              ? null
              : () {
                  if (_currentStep < 3) {
                    setState(() => _currentStep++);
                  } else {
                    _submit();
                  }
                },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: _loading
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : Text(_currentStep < 3 ? 'مرحله بعد' : 'ثبت و ارسال نهایی پیشنهاد'),
        ),
      ],
    );
  }
}
