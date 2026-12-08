import 'package:flutter/material.dart';
import 'package:parlink_web/core/api.dart';
import 'package:parlink_web/core/theme.dart';
import 'package:parlink_web/features/contact_requests/presentation/my_contact_requests_web_page.dart';

/// فرم ثبت درخواست ارتباط مردمی با نماینده در نسخه وب.
class RequestContactFormWebPage extends StatefulWidget {
  const RequestContactFormWebPage({
    super.key,
    required this.representativeId,
    required this.representativeName,
    this.district,
  });

  final int representativeId;
  final String representativeName;
  final String? district;

  @override
  State<RequestContactFormWebPage> createState() =>
      _RequestContactFormWebPageState();
}

class _RequestContactFormWebPageState extends State<RequestContactFormWebPage> {
  final _api = ApiClient();
  final _descController = TextEditingController();

  String _subject = 'follow_up';
  String _priority = 'normal';
  bool _submitting = false;
  String? _error;

  static const List<Map<String, String>> _subjects = [
    {'key': 'follow_up', 'title': 'پیگیری نامه یا پرونده'},
    {'key': 'local_issue', 'title': 'مشکل یا معضل محلی و شهری'},
    {'key': 'proposal', 'title': 'طرح پیشنهاد و ایده'},
    {'key': 'criticism', 'title': 'انتقاد یا گزارش'},
    {'key': 'other', 'title': 'سایر موارد'},
  ];

  static const List<Map<String, String>> _priorities = [
    {'key': 'normal', 'title': 'عادی'},
    {'key': 'important', 'title': 'مهم'},
    {'key': 'urgent', 'title': 'فوری'},
  ];

  @override
  void dispose() {
    _descController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final text = _descController.text.trim();
    if (text.length < 10) {
      setState(() => _error = 'توضیحات درخواست باید حداقل ۱۰ کاراکتر باشد.');
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      await _api.post(
        '/api/contact-requests',
        body: {
          'representativeId': widget.representativeId,
          'subject': _subject,
          'priority': _priority,
          'description': text,
        },
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('درخواست ارتباط با موفقیت ثبت شد.'),
          backgroundColor: AppColors.success,
        ),
      );

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => const MyContactRequestsWebPage(),
        ),
      );
    } on Object catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'ثبت درخواست با خطا مواجه شد: $e';
        _submitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('ثبت درخواست ارتباط با نماینده'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: const BorderSide(color: AppColors.border),
              ),
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // بنر نماینده
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          const CircleAvatar(
                            radius: 24,
                            backgroundColor: AppColors.primary,
                            child: Icon(Icons.person, color: Colors.white),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.representativeName,
                                  style: textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                if (widget.district != null) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    widget.district!,
                                    style: textTheme.bodySmall?.copyWith(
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
                    const SizedBox(height: 24),

                    // موضوع درخواست
                    Text('موضوع درخواست', style: textTheme.labelLarge),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue: _subject,
                      items: _subjects.map((s) {
                        return DropdownMenuItem(
                          value: s['key'],
                          child: Text(s['title']!),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) setState(() => _subject = val);
                      },
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.category_outlined, size: 20),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // اولویت
                    Text('اولویت رسیدگی', style: textTheme.labelLarge),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue: _priority,
                      items: _priorities.map((p) {
                        return DropdownMenuItem(
                          value: p['key'],
                          child: Text(p['title']!),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) setState(() => _priority = val);
                      },
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.flag_outlined, size: 20),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // شرح درخواست
                    Text('شرح و متن پیام', style: textTheme.labelLarge),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _descController,
                      maxLines: 6,
                      decoration: const InputDecoration(
                        hintText: 'شرح کامل درخواست، مشکل یا پیشنهاد خود را بنویسید…',
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: 16),

                    if (_error != null) ...[
                      Text(
                        _error!,
                        style: const TextStyle(color: Colors.red, fontSize: 13),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                    ],

                    FilledButton.icon(
                      onPressed: _submitting ? null : _submit,
                      icon: _submitting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.send_rounded, size: 18),
                      label: Text(_submitting ? 'در حال ثبت…' : 'ارسال درخواست'),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
