import 'package:flutter/material.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/widgets/parlink_app_bar.dart';
import 'package:parlink/features/city_council/data/city_council_repository.dart';
import 'package:parlink/features/city_council/domain/council_models.dart';
import 'package:parlink/features/community/data/community_store.dart';
import 'package:parlink/features/laws/data/laws_repository.dart';
import 'package:parlink/features/laws/domain/models/law.dart';
import 'package:parlink/features/people_network/presentation/widgets/dialogue_widgets.dart';

class AttachResult {
  const AttachResult({
    this.suggestionId,
    this.lawId,
    this.resolutionId,
    this.councilSuggestionId,
    this.label,
    this.pollQuestion,
    this.pollOptions,
  });

  final int? suggestionId;
  final int? lawId;
  final int? resolutionId;
  final int? councilSuggestionId;
  final String? label;
  final String? pollQuestion;
  final List<String>? pollOptions;
}

class AttachToPostPage extends StatefulWidget {
  const AttachToPostPage({
    super.key,
    this.isCouncil = false,
    this.cityId,
  });

  final bool isCouncil;
  final int? cityId;

  @override
  State<AttachToPostPage> createState() => _AttachToPostPageState();
}

class _AttachToPostPageState extends State<AttachToPostPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  final _lawRepo = LawsRepository();
  final _councilRepo = CityCouncilRepository();
  final _searchCtrl = TextEditingController();
  List<LawSummary> _laws = [];
  List<CityResolutionItem> _resolutions = [];
  List<CouncilSuggestionItem> _councilSuggestions = [];
  bool _loadingLaws = false;
  bool _loadingCouncil = false;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    if (widget.isCouncil) {
      _loadCouncilData();
    } else {
      CommunityStore.instance.syncFromServer();
      _searchLaws();
    }
  }

  Future<void> _loadCouncilData([String? q]) async {
    setState(() => _loadingCouncil = true);
    try {
      final resList = await _councilRepo.fetchResolutions(cityId: widget.cityId, q: q);
      final sugList = await _councilRepo.fetchSuggestions(cityId: widget.cityId, q: q);
      if (!mounted) return;
      setState(() {
        _resolutions = resList;
        _councilSuggestions = sugList;
        _loadingCouncil = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingCouncil = false);
    }
  }

  @override
  void dispose() {
    _tabs.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _searchLaws([String? q]) async {
    setState(() => _loadingLaws = true);
    try {
      final result = await _lawRepo.fetchLaws(page: 1, query: q);
      if (!mounted) return;
      setState(() {
        _laws = result.items;
        _loadingLaws = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingLaws = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = CommunityStore.instance;
    final isCouncil = widget.isCouncil;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: parlinkAppBar(
        context,
        title: isCouncil ? 'افزودن پیوند شهری' : 'افزودن به پست',
        bottom: TabBar(
          controller: _tabs,
          labelColor: isCouncil ? AppColors.moduleViolet : AppColors.moduleGreen,
          unselectedLabelColor: AppColors.textMuted,
          indicatorColor: isCouncil ? AppColors.moduleViolet : AppColors.moduleGreen,
          tabs: isCouncil
              ? const [
                  Tab(text: 'مصوبات شورا'),
                  Tab(text: 'پیشنهادهای شهر'),
                ]
              : const [
                  Tab(text: 'پیشنهاد'),
                  Tab(text: 'قانون'),
                ],
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: DialogueHeroBanner(
              asset: DialogueAssets.bannerAttach,
              title: isCouncil ? 'پیوند مرتبط شهری' : 'پیوند مرتبط',
              subtitle: isCouncil
                  ? 'یک مصوبه یا پیشنهاد شورای شهر را به گفتگوی محله پیوند دهید.'
                  : 'یک پیشنهاد مردمی یا قانون مرتبط را به پست وصل کنید.',
              height: 120,
            ),
          ),
          Expanded(
            child: isCouncil
                ? TabBarView(
                    controller: _tabs,
                    children: [
                      _loadingCouncil
                          ? const Center(child: CircularProgressIndicator(color: AppColors.moduleViolet))
                          : _resolutions.isEmpty
                              ? const Center(child: Text('مصوبه‌ای یافت نشد.'))
                              : ListView.separated(
                                  padding: const EdgeInsets.all(16),
                                  itemCount: _resolutions.length,
                                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                                  itemBuilder: (context, i) {
                                    final res = _resolutions[i];
                                    return ListTile(
                                      tileColor: Colors.white,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                      title: Text(res.title),
                                      subtitle: Text(
                                        res.summary,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      trailing: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: AppColors.moduleViolet.withValues(alpha: 0.1),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          res.category,
                                          style: const TextStyle(fontSize: 11, color: AppColors.moduleViolet),
                                        ),
                                      ),
                                      onTap: () {
                                        Navigator.pop(
                                          context,
                                          AttachResult(
                                            resolutionId: res.id,
                                            label: 'مصوبه: ${res.title}',
                                          ),
                                        );
                                      },
                                    );
                                  },
                                ),
                      _loadingCouncil
                          ? const Center(child: CircularProgressIndicator(color: AppColors.moduleViolet))
                          : _councilSuggestions.isEmpty
                              ? const Center(child: Text('پیشنهادی ثبت نشده است.'))
                              : ListView.separated(
                                  padding: const EdgeInsets.all(16),
                                  itemCount: _councilSuggestions.length,
                                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                                  itemBuilder: (context, i) {
                                    final sug = _councilSuggestions[i];
                                    return ListTile(
                                      tileColor: Colors.white,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                      title: Text(sug.title),
                                      subtitle: Text(
                                        sug.description,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      trailing: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: AppColors.moduleOrange.withValues(alpha: 0.1),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          sug.commissionTitle,
                                          style: const TextStyle(fontSize: 11, color: AppColors.moduleOrange),
                                        ),
                                      ),
                                      onTap: () {
                                        Navigator.pop(
                                          context,
                                          AttachResult(
                                            councilSuggestionId: sug.id,
                                            label: 'پیشنهاد: ${sug.title}',
                                          ),
                                        );
                                      },
                                    );
                                  },
                                ),
                    ],
                  )
                : TabBarView(
                    controller: _tabs,
                    children: [
                      ListenableBuilder(
                        listenable: store,
                        builder: (context, _) {
                          final items = store.suggestions;
                          if (items.isEmpty) {
                            return const Center(
                              child: Text('پیشنهاد منتشرشده‌ای پیدا نشد.'),
                            );
                          }
                          return ListView.separated(
                            padding: const EdgeInsets.all(16),
                            itemCount: items.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 8),
                            itemBuilder: (context, i) {
                              final s = items[i];
                              final remoteId = s.remoteId ?? int.tryParse(s.id);
                              return ListTile(
                                tileColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                title: Text(s.title),
                                subtitle: Text(
                                  s.description,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                onTap: () {
                                  Navigator.pop(
                                    context,
                                    AttachResult(
                                      suggestionId: remoteId,
                                      label: 'پیشنهاد: ${s.title}',
                                    ),
                                  );
                                },
                              );
                            },
                          );
                        },
                      ),
                      Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                            child: TextField(
                              controller: _searchCtrl,
                              onSubmitted: _searchLaws,
                              decoration: InputDecoration(
                                hintText: 'جستجوی قانون…',
                                prefixIcon: const Icon(Icons.search),
                                filled: true,
                                fillColor: Colors.white,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: _loadingLaws
                                ? const Center(
                                    child: CircularProgressIndicator(
                                      color: AppColors.moduleGreen,
                                    ),
                                  )
                                : ListView.separated(
                                    padding: const EdgeInsets.all(16),
                                    itemCount: _laws.length,
                                    separatorBuilder: (_, __) =>
                                        const SizedBox(height: 8),
                                    itemBuilder: (context, i) {
                                      final law = _laws[i];
                                      return ListTile(
                                        tileColor: Colors.white,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(14),
                                        ),
                                        title: Text(law.title),
                                        onTap: () {
                                          Navigator.pop(
                                            context,
                                            AttachResult(
                                              lawId: law.id,
                                              label: 'قانون: ${law.title}',
                                            ),
                                          );
                                        },
                                      );
                                    },
                                  ),
                          ),
                        ],
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
