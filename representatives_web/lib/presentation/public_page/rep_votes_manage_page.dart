import 'package:flutter/material.dart';
import 'package:parlink_representatives_web/core/api/rep_votes_api.dart';
import 'package:parlink_representatives_web/core/theme/app_colors.dart';
import 'package:parlink_representatives_web/core/widgets/common.dart';

/// مدیریت آرا و مواضع + ساعات دفتر برای صفحه عمومی در وب.
class RepVotesManagePage extends StatefulWidget {
  const RepVotesManagePage({super.key});

  @override
  State<RepVotesManagePage> createState() => _RepVotesManagePageState();
}

class _RepVotesManagePageState extends State<RepVotesManagePage> {
  List<RepVoteItem> _items = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final items = await RepVotesApi.list();
    if (!mounted) return;
    setState(() {
      _items = items;
      _loading = false;
    });
  }

  Future<void> _compose() async {
    final titleCtrl = TextEditingController();
    final bodyCtrl = TextEditingController();
    final sourceCtrl = TextEditingController();
    var type = 'vote';
    var result = 'for';

    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: StatefulBuilder(
          builder: (context, setLocal) => AlertDialog(
            title: const Text('ثبت رأی / موضع'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    value: type,
                    decoration: const InputDecoration(labelText: 'نوع'),
                    items: const [
                      DropdownMenuItem(value: 'vote', child: Text('رأی')),
                      DropdownMenuItem(value: 'stance', child: Text('موضع')),
                    ],
                    onChanged: (v) => setLocal(() => type = v ?? 'vote'),
                  ),
                  if (type == 'vote') ...[
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      value: result,
                      decoration: const InputDecoration(labelText: 'نتیجه رأی'),
                      items: const [
                        DropdownMenuItem(value: 'for', child: Text('موافق')),
                        DropdownMenuItem(value: 'against', child: Text('مخالف')),
                        DropdownMenuItem(value: 'abstain', child: Text('ممتنع')),
                        DropdownMenuItem(
                          value: 'unavailable',
                          child: Text('در دسترس نیست'),
                        ),
                      ],
                      onChanged: (v) => setLocal(() => result = v ?? 'for'),
                    ),
                  ],
                  const SizedBox(height: 8),
                  TextField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(labelText: 'عنوان'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: bodyCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(labelText: 'توضیح'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: sourceCtrl,
                    decoration: const InputDecoration(labelText: 'منبع'),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('انصراف'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('ثبت'),
              ),
            ],
          ),
        ),
      ),
    );
    if (ok != true) return;
    final title = titleCtrl.text.trim();
    if (title.isEmpty) {
      showToast(context, 'عنوان الزامی است.');
      return;
    }
    try {
      final item = await RepVotesApi.create(
        title: title,
        entryType: type,
        body: bodyCtrl.text.trim(),
        voteResult: type == 'vote' ? result : null,
        sourceLabel: sourceCtrl.text.trim(),
        actionLabel: type == 'vote' ? 'مشاهده منبع' : 'دیدن سخنرانی',
      );
      if (!mounted) return;
      if (item == null) {
        showToast(context, 'ثبت ناموفق بود.');
        return;
      }
      showToast(context, 'ثبت شد.');
      await _load();
    } on RepVotesApiException catch (e) {
      if (!mounted) return;
      showToast(context, e.message);
    }
  }

  Future<void> _editProfileExtras() async {
    final hoursCtrl = TextEditingController();
    final commissionCtrl = TextEditingController();
    final tagsCtrl = TextEditingController();
    final introCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('اطلاعات صفحه عمومی'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: introCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'معرفی عمومی'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: hoursCtrl,
                  decoration: const InputDecoration(
                    labelText: 'ساعات پاسخ‌گویی دفتر',
                    hintText: 'شنبه تا چهارشنبه، ۹ تا ۱۴',
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: commissionCtrl,
                  decoration: const InputDecoration(labelText: 'کمیسیون'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: tagsCtrl,
                  decoration: const InputDecoration(
                    labelText: 'تگ‌های علایق',
                    hintText: 'آموزش، اشتغال، سلامت',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('انصراف'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('ذخیره'),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final tags = tagsCtrl.text
        .split(RegExp(r'[,،]'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    final saved = await RepVotesApi.updatePublicProfile(
      publicIntro: introCtrl.text.trim(),
      officeHours: hoursCtrl.text.trim(),
      commissionLabel: commissionCtrl.text.trim(),
      interestTags: tags,
    );
    if (!mounted) return;
    showToast(context, saved ? 'ذخیره شد.' : 'ذخیره ناموفق بود.');
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          foregroundColor: AppColors.textPrimary,
          title: const Text('آرا، مواضع و پروفایل عمومی'),
          actions: [
            IconButton(
              tooltip: 'ساعات دفتر و معرفی',
              onPressed: _editProfileExtras,
              icon: const Icon(Icons.badge_outlined),
            ),
            IconButton(
              tooltip: 'ثبت جدید',
              onPressed: _compose,
              icon: const Icon(Icons.add_rounded),
            ),
          ],
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200),
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: _load,
                    child: _items.isEmpty
                        ? ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            children: const [
                              SizedBox(height: 80),
                              Center(child: Text('موردی ثبت نشده است.')),
                            ],
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                            itemCount: _items.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 10),
                            itemBuilder: (context, i) {
                              final item = _items[i];
                              return ListTile(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  side: const BorderSide(color: AppColors.border),
                                ),
                                tileColor: Colors.white,
                                title: Text(
                                  item.title,
                                  style: const TextStyle(fontWeight: FontWeight.w800),
                                ),
                                subtitle: Text(
                                  item.entryType == 'vote'
                                      ? 'رأی · ${item.voteResult ?? ''}'
                                      : 'موضع',
                                ),
                                trailing: IconButton(
                                  icon: const Icon(Icons.delete_outline_rounded),
                                  onPressed: () async {
                                    final ok = await RepVotesApi.delete(item.id);
                                    if (!mounted) return;
                                    showToast(
                                      context,
                                      ok ? 'حذف شد.' : 'حذف ناموفق بود.',
                                    );
                                    if (ok) await _load();
                                  },
                                ),
                              );
                            },
                          ),
                  ),
          ),
        ),
      ),
    );
  }
}
