import 'package:flutter/material.dart';
import 'package:parlink_web/core/api.dart';
import 'package:parlink_web/core/theme.dart';
import 'package:parlink_web/core/utils.dart';

class CityCouncilWebPage extends StatefulWidget {
  const CityCouncilWebPage({super.key});

  @override
  State<CityCouncilWebPage> createState() => _CityCouncilWebPageState();
}

class _CityCouncilWebPageState extends State<CityCouncilWebPage>
    with SingleTickerProviderStateMixin {
  final _api = ApiClient();
  late TabController _tabController;

  bool _loading = true;
  Map<String, dynamic>? _council;
  List<dynamic> _members = [];
  List<dynamic> _resolutions = [];
  List<dynamic> _facts = [];

  String _searchMember = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadAll();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    setState(() => _loading = true);
    try {
      final councilRes = await _api.get('/api/councils/mine');
      final cData = councilRes['data'] as Map<String, dynamic>? ?? {};

      final membersRes = await _api.get('/api/council-members');
      final mList = membersRes['data'] as List<dynamic>? ?? [];

      final resolutionsRes = await _api.get('/api/city-resolutions');
      final rList = resolutionsRes['data'] as List<dynamic>? ?? [];

      if (mounted) {
        setState(() {
          _council = cData['council'] as Map<String, dynamic>? ?? {};
          _facts = cData['facts'] as List<dynamic>? ?? [];
          _members = mList;
          _resolutions = rList;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('شورای اسلامی شهر و مدیریت شهری'),
        centerTitle: true,
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 1,
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textMuted,
          indicatorColor: AppColors.primary,
          tabs: const [
            Tab(text: 'معرفی و آمار شورا', icon: Icon(Icons.apartment_rounded)),
            Tab(text: 'اعضای شورا', icon: Icon(Icons.people_outline)),
            Tab(text: 'مصوبات و تصمیمات شهر', icon: Icon(Icons.gavel_rounded)),
          ],
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : TabBarView(
              controller: _tabController,
              children: [
                _buildOverviewTab(),
                _buildMembersTab(),
                _buildResolutionsTab(),
              ],
            ),
    );
  }

  Widget _buildOverviewTab() {
    final c = _council ?? {};
    final cityName = c['city_name']?.toString() ?? 'تهران';
    final term = c['term_label']?.toString() ?? 'دوره ششم';
    final overview = c['overview']?.toString() ?? '';

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        // Header Card
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      cityName,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    term,
                    style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.textMuted),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(overview, style: const TextStyle(height: 1.8, fontSize: 14)),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // Facts
        const Text(
          'شورای شهر چه می‌کند؟',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 14),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: 2.4,
          ),
          itemCount: _facts.length,
          itemBuilder: (context, i) {
            final f = _facts[i] as Map<String, dynamic>;
            return Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(f['title'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  const SizedBox(height: 6),
                  Expanded(
                    child: Text(
                      f['body'] ?? '',
                      style: const TextStyle(color: AppColors.textMuted, fontSize: 12, height: 1.5),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildMembersTab() {
    var list = _members.whereType<Map<String, dynamic>>().toList();
    if (_searchMember.trim().isNotEmpty) {
      final q = _searchMember.trim().toLowerCase();
      list = list.where((m) {
        final name = (m['full_name'] ?? '').toString().toLowerCase();
        final dist = (m['district'] ?? '').toString().toLowerCase();
        return name.contains(q) || dist.contains(q);
      }).toList();
    }

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  onChanged: (v) => setState(() => _searchMember = v),
                  decoration: InputDecoration(
                    hintText: 'جستجو نام عضو یا منطقه…',
                    prefixIcon: const Icon(Icons.search),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: GridView.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                childAspectRatio: 1.6,
              ),
              itemCount: list.length,
              itemBuilder: (context, i) {
                final m = list[i];
                final name = m['full_name'] ?? '';
                final role = m['role'] ?? 'عضو شورا';
                final dist = m['district'] ?? '';
                final comm = m['commission'] ?? '';

                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            child: Text(name.isNotEmpty ? name[0] : '؟'),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                Text(role, style: const TextStyle(color: AppColors.primary, fontSize: 12)),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      Text('منطقه: $dist', style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                      Text('کمیسیون: $comm', style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResolutionsTab() {
    final list = _resolutions.whereType<Map<String, dynamic>>().toList();

    return ListView.separated(
      padding: const EdgeInsets.all(24),
      itemCount: list.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, i) {
        final r = list[i];
        final title = r['title'] ?? '';
        final summary = r['summary'] ?? '';
        final status = r['status'] ?? '';
        final cat = r['category'] ?? '';
        final date = r['date_label'] ?? '';

        return Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(status, style: const TextStyle(color: AppColors.primary, fontSize: 11, fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(width: 8),
                  Text(cat, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                  const Spacer(),
                  Text(toPersianDigits(date), style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                ],
              ),
              const SizedBox(height: 10),
              Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Text(summary, style: const TextStyle(color: AppColors.textMuted, height: 1.5, fontSize: 13)),
            ],
          ),
        );
      },
    );
  }
}
