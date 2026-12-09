import 'package:flutter/material.dart';
import 'package:parlink_representatives/core/theme/app_colors.dart';
import 'package:parlink_representatives/core/utils/persian_digits.dart';
import 'package:parlink_representatives/core/widgets/common.dart';
import 'package:parlink_representatives/core/widgets/parl_avatar.dart';
import 'package:parlink_representatives/domain/models/rep_space.dart';
import 'package:parlink_representatives/domain/store/mock_store.dart';
import 'package:parlink_representatives/presentation/experience_transfer/experience_form_page.dart';
import 'package:parlink_representatives/presentation/rep_network/rep_network_page.dart';

/// «فضای نمایندگان» — صفحه مشترک بین خود نمایندگان.
///
/// تب «تجربه‌ها»: اشتراک تجربه درباره یک موضوع (مثلاً انرژی).
/// تب «موضوعات پرتکرار»: چالش‌هایی که مردم زیاد با آن مراجعه می‌کنند و
/// نمایندگان باید برایشان فکری کنند.
class RepSpacePage extends StatefulWidget {
  const RepSpacePage({super.key});

  @override
  State<RepSpacePage> createState() => _RepSpacePageState();
}

class _RepSpacePageState extends State<RepSpacePage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    _tabs.addListener(() {
      if (!_tabs.indexIsChanging) setState(() {});
    });
    MockStore.instance.ensureRepSpaceSynced();
    MockStore.instance.refreshRepSpaceFromServer();
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _openChat() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const RepNetworkPage()),
    );
  }

  Future<void> _addExperience() async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const ExperienceFormPage()),
    );
    if (saved == true) {
      await MockStore.instance.refreshRepSpaceFromServer();
    }
  }

  Future<void> _flagTopic() async {
    final titleController = TextEditingController();
    final descriptionController = TextEditingController();
    final inquiriesController = TextEditingController(text: '0');

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('معرفی موضوع پرتکرار'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleController,
              decoration: const InputDecoration(
                labelText: 'عنوان (مثلاً: چالش تعهدات ارزی)',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: descriptionController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'شرح چالش و پیشنهاد',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: inquiriesController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'تخمین مراجعات مردمی',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('انصراف'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('ثبت موضوع'),
          ),
        ],
      ),
    );

    final title = titleController.text.trim();
    final description = descriptionController.text.trim();
    final inquiries = int.tryParse(inquiriesController.text) ?? 0;
    titleController.dispose();
    descriptionController.dispose();
    inquiriesController.dispose();

    if (confirmed != true || title.isEmpty) return;
    final topic = await MockStore.instance.flagHotTopic(
      title: title,
      description: description,
      domainLabel: 'عمومی',
      inquiryCount: inquiries,
    );
    if (!mounted) return;
    showToast(
      context,
      topic != null ? 'موضوع پرتکرار ثبت شد.' : 'ثبت موضوع ناموفق بود.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final isExperiences = _tabs.index == 0;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppColors.textPrimary,
        toolbarHeight: 72,
        titleSpacing: 8,
        title: const Text(
          'فضای نمایندگان',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 10),
            child: FilledButton.tonalIcon(
              onPressed: _openChat,
              icon: const Icon(Icons.forum_outlined, size: 18),
              label: const Text(
                'گفتگو با نمایندگان',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
              ),
              style: FilledButton.styleFrom(
                foregroundColor: AppColors.primaryDark,
                backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                visualDensity: VisualDensity.compact,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(54),
          child: Container(
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 6),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: TabBar(
              controller: _tabs,
              labelColor: Colors.white,
              unselectedLabelColor: AppColors.textSecondary,
              indicatorSize: TabBarIndicatorSize.tab,
              dividerColor: Colors.transparent,
              indicator: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(12),
              ),
              labelStyle: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
              unselectedLabelStyle: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
              tabs: const [
                Tab(height: 44, text: 'تجربه‌های همکاران'),
                Tab(height: 44, text: 'موضوعات پرتکرار'),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: isExperiences ? _addExperience : _flagTopic,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: Icon(
          isExperiences
              ? Icons.add_rounded
              : Icons.local_fire_department_rounded,
        ),
        label: Text(
          isExperiences ? 'افزودن تجربه' : 'معرفی موضوع',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: const [
          _ExperiencesTab(),
          _HotTopicsTab(),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// تب تجربه‌ها
// ---------------------------------------------------------------------------
class _ExperiencesTab extends StatefulWidget {
  const _ExperiencesTab();

  @override
  State<_ExperiencesTab> createState() => _ExperiencesTabState();
}

class _ExperiencesTabState extends State<_ExperiencesTab> {
  String _topicFilter = '';

  @override
  Widget build(BuildContext context) {
    final store = MockStore.instance;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final topics = store.experienceTopics.toList();
        final experiences = store.experiencesByTopic(_topicFilter);
        return Column(
          children: [
            SizedBox(
              height: 46,
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                scrollDirection: Axis.horizontal,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: ChoiceChip(
                      label: const Text('همه موضوع‌ها'),
                      selected: _topicFilter.isEmpty,
                      onSelected: (_) => setState(() => _topicFilter = ''),
                    ),
                  ),
                  for (final topic in topics)
                    Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: ChoiceChip(
                        label: Text(topic),
                        selected: _topicFilter == topic,
                        onSelected: (_) => setState(() => _topicFilter = topic),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: experiences.isEmpty
                  ? const EmptyState(
                      icon: Icons.forum_outlined,
                      title: 'هنوز تجربه‌ای نیست',
                      subtitle:
                          'اولین نفری باشید که تجربه پیگیری موفق خود را با همکاران به اشتراک می‌گذارد.',
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                      itemCount: experiences.length,
                      itemBuilder: (context, index) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _ExperienceCard(experience: experiences[index]),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _ExperienceCard extends StatelessWidget {
  const _ExperienceCard({required this.experience});

  final RepExperience experience;

  @override
  Widget build(BuildContext context) {
    final store = MockStore.instance;
    final textTheme = Theme.of(context).textTheme;
    return GroupCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ParlAvatar(initials: experience.authorName.initialsOf(), size: 40, tintIndex: 2),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      experience.authorName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      experience.timeAgo,
                      style: textTheme.labelSmall?.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.secondary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  experience.topic,
                  style: textTheme.labelSmall?.copyWith(
                    color: AppColors.secondary,
                    fontWeight: FontWeight.w800,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            experience.title,
            style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            experience.body,
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
              height: 1.7,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(
                experience.likedByMe
                    ? Icons.favorite_rounded
                    : Icons.favorite_outline_rounded,
                size: 18,
                color: experience.likedByMe ? AppColors.error : AppColors.textMuted,
              ),
              const SizedBox(width: 4),
              Text(
                toPersianNumber(experience.likes),
                style: textTheme.labelSmall?.copyWith(
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: () => store.toggleExperienceLike(experience.id),
                icon: const Icon(Icons.thumb_up_outlined, size: 16),
                label: const Text('مفید بود'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// تب موضوعات پرتکرار
// ---------------------------------------------------------------------------
class _HotTopicsTab extends StatelessWidget {
  const _HotTopicsTab();

  @override
  Widget build(BuildContext context) {
    final store = MockStore.instance;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final topics = store.hotTopics;
        if (topics.isEmpty) {
          return const EmptyState(
            icon: Icons.local_fire_department_outlined,
            title: 'موضوعی ثبت نشده',
            subtitle:
                'چالش‌هایی که مردم زیادی با آن به دفتر مراجعه می‌کنند را ثبت کنید تا بین نمایندگان پیگیری شود.',
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
          itemCount: topics.length,
          itemBuilder: (context, index) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _HotTopicCard(topic: topics[index]),
            );
          },
        );
      },
    );
  }
}

class _HotTopicCard extends StatelessWidget {
  const _HotTopicCard({required this.topic});

  final HotTopic topic;

  Color get _statusColor => switch (topic.status) {
        HotTopicStatus.open => const Color(0xFF9A6A00),
        HotTopicStatus.inReview => AppColors.secondary,
        HotTopicStatus.escalated => const Color(0xFF7A4FB8),
      };

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return GroupCard(
      padding: const EdgeInsets.all(14),
      onTap: () => _showActions(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: const Color(0xFFFDEBEA),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.local_fire_department_rounded,
                  color: Color(0xFFE8622C),
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  topic.title,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: _statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  topic.status.label,
                  style: textTheme.labelSmall?.copyWith(
                    color: _statusColor,
                    fontWeight: FontWeight.w800,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            topic.description,
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
              height: 1.7,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.groups_outlined, size: 16, color: AppColors.textMuted),
              const SizedBox(width: 4),
              Text(
                '${toPersianNumber(topic.inquiryCount)} مراجعه مردمی',
                style: textTheme.labelSmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(width: 14),
              const Icon(Icons.how_to_reg_rounded, size: 16, color: AppColors.textMuted),
              const SizedBox(width: 4),
              Text(
                '${toPersianNumber(topic.confirmCount)} تأیید نماینده',
                style: textTheme.labelSmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const Spacer(),
              if (topic.confirmedByMe)
                const Icon(Icons.check_circle_rounded, size: 18, color: AppColors.primary),
            ],
          ),
        ],
      ),
    );
  }

  void _showActions(BuildContext context) {
    final store = MockStore.instance;
    showOptionSheet<Object>(
      context,
      title: topic.title,
      options: [
        if (!topic.confirmedByMe)
          const SheetOption(
            label: 'تأیید این موضوع',
            subtitle: 'نشان می‌دهد دفتر شما هم این چالش را پرتکرار می‌بیند',
            icon: Icons.how_to_reg_rounded,
            value: 'confirm',
          ),
        const SheetOption(
          label: 'در حال بررسی',
          icon: Icons.manage_search_rounded,
          value: 'review',
        ),
        const SheetOption(
          label: 'ارتقا به کمیسیون',
          subtitle: 'برای تصمیم و طرح مشترک به کمیسیون برود',
          icon: Icons.account_balance_rounded,
          value: 'escalate',
        ),
      ],
    ).then((value) async {
      if (!context.mounted || value == null) return;
      if (value == 'confirm') {
        await store.confirmHotTopic(topic.id);
        if (context.mounted) showToast(context, 'موضوع تأیید شد.');
      } else if (value == 'review') {
        await store.setHotTopicStatus(topic.id, HotTopicStatus.inReview);
      } else if (value == 'escalate') {
        await store.setHotTopicStatus(topic.id, HotTopicStatus.escalated);
      }
    });
  }
}

extension on String {
  String initialsOf() {
    final parts = trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'ن';
    String first(String s) => String.fromCharCode(s.runes.first);
    if (parts.length == 1) return first(parts.first);
    return '${first(parts.first)}${first(parts.last)}';
  }
}
