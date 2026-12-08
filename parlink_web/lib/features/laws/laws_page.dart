import 'package:flutter/material.dart';
import 'package:parlink_web/core/api.dart';
import 'package:parlink_web/core/theme.dart';
import 'package:parlink_web/features/laws/law_ai_page.dart';

/// بانک قوانین — فهرست با جست‌وجو و صفحه جزئیات (متن روان‌شده).
class LawsPage extends StatefulWidget {
  const LawsPage({super.key});

  @override
  State<LawsPage> createState() => _LawsPageState();
}

class _LawsPageState extends State<LawsPage> {
  final _searchController = TextEditingController();
  List<Map<String, dynamic>> _items = [];
  int _total = 0;
  int _page = 1;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load(reset: true);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load({bool reset = false}) async {
    if (reset) {
      setState(() {
        _loading = true;
        _error = null;
      });
    } else {
      setState(() => _loadingMore = true);
    }
    try {
      final page = reset ? 1 : _page + 1;
      final data = await ApiClient().get(
        '/api/laws?page=$page&perPage=20'
        '${_query.isNotEmpty ? '&q=${Uri.encodeQueryComponent(_query)}' : ''}',
      );
      final items = (data['items'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .toList();
      if (!mounted) return;
      setState(() {
        if (reset) {
          _items = items;
        } else {
          _items.addAll(items);
        }
        _total = (data['total'] as num?)?.toInt() ?? 0;
        _page = page;
        _loading = false;
        _loadingMore = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadingMore = false;
        if (reset) _error = e.message;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadingMore = false;
        if (reset) _error = 'بارگذاری قوانین ناموفق بود.';
      });
    }
  }

  void _search(String value) {
    _query = value.trim();
    _load(reset: true);
  }

  bool get _hasMore => _page * 20 < _total;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: OutlinedButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const LawAiPage()),
            ),
            icon: const Icon(Icons.auto_awesome_rounded, size: 18),
            label: const Text('قوانین و هوش مصنوعی'),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: TextField(
            controller: _searchController,
            decoration: const InputDecoration(
              hintText: 'جست‌وجوی قوانین…',
              prefixIcon: Icon(Icons.search_rounded, size: 20),
              suffixIcon: null,
            ),
            onSubmitted: _search,
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(_error!),
                          const SizedBox(height: 12),
                          FilledButton(
                            onPressed: () => _load(reset: true),
                            child: const Text('تلاش مجدد'),
                          ),
                        ],
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: () => _load(reset: true),
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        itemCount: _items.length + (_hasMore ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (index >= _items.length) {
                            if (_loadingMore) {
                              return const Padding(
                                padding: EdgeInsets.all(16),
                                child: Center(
                                  child: SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(strokeWidth: 2.5),
                                  ),
                                ),
                              );
                            }
                            return Padding(
                              padding: const EdgeInsets.all(8),
                              child: Center(
                                child: OutlinedButton(
                                  onPressed: () => _load(),
                                  child: const Text('قوانین بیشتر'),
                                ),
                              ),
                            );
                          }
                          final law = _items[index];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(18),
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => LawDetailPage(law: law),
                                ),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      width: 42,
                                      height: 42,
                                      decoration: BoxDecoration(
                                        color: AppColors.primary.withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(13),
                                      ),
                                      child: const Icon(
                                        Icons.menu_book_rounded,
                                        color: AppColors.primary,
                                        size: 21,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            law['title']?.toString() ?? '',
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleSmall
                                                ?.copyWith(
                                                  fontWeight: FontWeight.w800,
                                                ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            [
                                              if (law['subject']?.toString().isNotEmpty == true)
                                                law['subject'].toString(),
                                              if (law['approvalDateJalali']?.toString().isNotEmpty == true)
                                                law['approvalDateJalali'].toString(),
                                              if (law['status']?.toString().isNotEmpty == true)
                                                law['status'].toString(),
                                            ].join(' · '),
                                            style: Theme.of(context)
                                                .textTheme
                                                .labelSmall
                                                ?.copyWith(
                                                  color: AppColors.textMuted,
                                                ),
                                          ),
                                          if (law['summary']?.toString().isNotEmpty == true) ...[
                                            const SizedBox(height: 6),
                                            Text(
                                              law['summary'].toString(),
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodySmall
                                                  ?.copyWith(
                                                    color: AppColors.textSecondary,
                                                    height: 1.6,
                                                  ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    const Icon(
                                      Icons.chevron_left_rounded,
                                      color: AppColors.textMuted,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
        ),
      ],
    );
  }
}

class LawDetailPage extends StatefulWidget {
  const LawDetailPage({super.key, required this.law});

  final Map<String, dynamic> law;

  @override
  State<LawDetailPage> createState() => _LawDetailPageState();
}

class _LawDetailPageState extends State<LawDetailPage> {
  Map<String, dynamic>? _detail;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await ApiClient().get('/api/laws/${widget.law['id']}');
      if (!mounted) return;
      setState(() {
        _detail = data['law'] as Map<String, dynamic>? ?? widget.law;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _error = 'بارگذاری قانون ناموفق بود.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('جزئیات قانون')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860),
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                  ? Center(child: Text(_error!))
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                      children: [
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _detail!['title']?.toString() ?? '',
                                  style: textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  children: [
                                    for (final entry in [
                                      if (_detail!['subject']?.toString().isNotEmpty == true)
                                        'موضوع: ${_detail!['subject']}',
                                      if (_detail!['approvalDateJalali']?.toString().isNotEmpty == true)
                                        'تصویب: ${_detail!['approvalDateJalali']}',
                                      if (_detail!['status']?.toString().isNotEmpty == true)
                                        'وضعیت: ${_detail!['status']}',
                                    ])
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
                                          entry,
                                          style: textTheme.labelSmall?.copyWith(
                                            color: AppColors.primaryDark,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (_detail!['summary']?.toString().isNotEmpty == true) ...[
                          const SizedBox(height: 12),
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(18),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'خلاصه',
                                    style: textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    _detail!['summary'].toString(),
                                    style: textTheme.bodySmall?.copyWith(
                                      color: AppColors.textSecondary,
                                      height: 1.8,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                        if (_detail!['bodyText']?.toString().trim().isNotEmpty == true) ...[
                          const SizedBox(height: 12),
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(18),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'متن بازنویسی‌شده',
                                    style: textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  _RewrittenBody(raw: _detail!['bodyText'].toString()),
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

/// نمایش ساده متن بازنویسی‌شده (بخش‌های «## …» به صورت تیتر).
class _RewrittenBody extends StatelessWidget {
  const _RewrittenBody({required this.raw});

  final String raw;

  @override
  Widget build(BuildContext context) {
    final sections = <({String? title, String body})>[];
    final lines = raw.split('\n');
    String? currentTitle;
    final buffer = <String>[];

    void flush() {
      if (buffer.isNotEmpty || currentTitle != null) {
        sections.add((title: currentTitle, body: buffer.join('\n').trim()));
      }
      buffer.clear();
    }

    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.startsWith('##')) {
        flush();
        currentTitle = trimmed.replaceFirst(RegExp(r'^##\s*'), '');
      } else {
        buffer.add(line);
      }
    }
    flush();

    final textTheme = Theme.of(context).textTheme;
    if (sections.isEmpty) {
      return Text(
        raw,
        style: textTheme.bodySmall?.copyWith(
          color: AppColors.textSecondary,
          height: 1.8,
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final section in sections) ...[
          if (section.title != null && section.title!.isNotEmpty) ...[
            Text(
              section.title!,
              style: textTheme.titleSmall?.copyWith(
                color: AppColors.primaryDark,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
          ],
          if (section.body.isNotEmpty) ...[
            Text(
              section.body,
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
                height: 1.8,
              ),
            ),
            const SizedBox(height: 14),
          ],
        ],
      ],
    );
  }
}