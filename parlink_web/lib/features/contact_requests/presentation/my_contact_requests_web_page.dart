import 'package:flutter/material.dart';
import 'package:parlink_web/core/api.dart';
import 'package:parlink_web/core/theme.dart';

/// مشاهده و پیگیری درخواست‌های ارتباط مردمی ثبت‌شده در نسخه وب.
class MyContactRequestsWebPage extends StatefulWidget {
  const MyContactRequestsWebPage({super.key});

  @override
  State<MyContactRequestsWebPage> createState() =>
      _MyContactRequestsWebPageState();
}

class _MyContactRequestsWebPageState extends State<MyContactRequestsWebPage> {
  final _api = ApiClient();
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _requests = [];

  @override
  void initState() {
    super.initState();
    _loadRequests();
  }

  Future<void> _loadRequests() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final res = await _api.get('/api/contact-requests');
      final list = (res['requests'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .toList();

      if (!mounted) return;
      setState(() {
        _requests = list;
        _loading = false;
      });
    } on Object catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'خطا در دریافت درخواست‌ها: $e';
        _loading = false;
      });
    }
  }

  void _showDetail(Map<String, dynamic> item) {
    showDialog<void>(
      context: context,
      builder: (context) {
        final subject = item['subject']?.toString() ?? 'درخواست ارتباط';
        final desc = item['description']?.toString() ?? 'بدون شرح';
        final status = item['status']?.toString() ?? 'pending';
        final response = item['officialResponse']?.toString() ??
            item['response']?.toString() ??
            'هنوز پاسخی ثبت نشده و درخواست در حال بررسی است.';

        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: Text(subject, style: const TextStyle(fontWeight: FontWeight.w800)),
          content: SizedBox(
            width: 500,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  _statusBadge(status),
                  const SizedBox(height: 16),
                  const Text('متن ارسالی شما:', style: TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  Text(desc, style: const TextStyle(color: AppColors.textSecondary, height: 1.5)),
                  const SizedBox(height: 18),
                  const Divider(),
                  const SizedBox(height: 10),
                  const Text('پاسخ رسمی دفتر نماینده:', style: TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Text(
                      response,
                      style: const TextStyle(height: 1.5, fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('بستن'),
            ),
          ],
        );
      },
    );
  }

  Widget _statusBadge(String status) {
    Color bg;
    Color fg;
    String label;

    switch (status) {
      case 'answered':
      case 'closed':
        bg = AppColors.success.withValues(alpha: 0.12);
        fg = AppColors.success;
        label = 'پاسخ داده شد';
      case 'in_progress':
      case 'reviewing':
        bg = AppColors.primary.withValues(alpha: 0.12);
        fg = AppColors.primary;
        label = 'در حال بررسی';
      default:
        bg = AppColors.warning.withValues(alpha: 0.15);
        fg = AppColors.warning;
        label = 'در انتظار بررسی';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
      child: Text(label, style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w700)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('درخواست‌های ارتباط مردمی من'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(_error!, style: const TextStyle(color: Colors.red)),
                            const SizedBox(height: 12),
                            FilledButton.icon(
                              onPressed: _loadRequests,
                              icon: const Icon(Icons.refresh_rounded),
                              label: const Text('تلاش مجدد'),
                            ),
                          ],
                        ),
                      )
                    : _requests.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.inbox_outlined,
                                    size: 64, color: AppColors.textMuted),
                                const SizedBox(height: 14),
                                const Text('شما تاکنون درخواست ارتباطی ثبت نکرده‌اید.'),
                              ],
                            ),
                          )
                        : ListView.separated(
                            itemCount: _requests.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final item = _requests[index];
                              final subject = item['subject']?.toString() ?? 'درخواست ارتباط';
                              final desc = item['description']?.toString() ?? '';
                              final status = item['status']?.toString() ?? 'pending';

                              return Card(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  side: const BorderSide(color: AppColors.border),
                                ),
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 20, vertical: 8),
                                  title: Text(subject,
                                      style: const TextStyle(fontWeight: FontWeight.w700)),
                                  subtitle: Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: Text(
                                      desc,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          color: AppColors.textSecondary, fontSize: 13),
                                    ),
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      _statusBadge(status),
                                      const SizedBox(width: 8),
                                      const Icon(Icons.chevron_left_rounded,
                                          color: AppColors.textMuted),
                                    ],
                                  ),
                                  onTap: () => _showDetail(item),
                                ),
                              );
                            },
                          ),
          ),
        ),
      ),
    );
  }
}
