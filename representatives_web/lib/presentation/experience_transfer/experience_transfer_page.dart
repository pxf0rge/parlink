import 'package:flutter/material.dart';
import 'package:parlink_representatives_web/core/theme/app_colors.dart';
import 'package:parlink_representatives_web/core/utils/persian_digits.dart';
import 'package:parlink_representatives_web/core/widgets/common.dart';
import 'package:parlink_representatives_web/core/widgets/feature_image.dart';
import 'package:parlink_representatives_web/domain/models/rep_space.dart';
import 'package:parlink_representatives_web/domain/store/mock_store.dart';
import 'package:parlink_representatives_web/presentation/experience_transfer/experience_form_page.dart';

/// «انتقال تجربه» — نمایندگان (به‌ویژه باتجربه‌ها و ادوار قبل) تجربه عملی
/// پیگیری‌ها و مدیریت دفتر را با همکاران به اشتراک می‌گذارند.
class ExperienceTransferPage extends StatefulWidget {
  const ExperienceTransferPage({super.key});

  @override
  State<ExperienceTransferPage> createState() => _ExperienceTransferPageState();
}

class _ExperienceTransferPageState extends State<ExperienceTransferPage> {
  String _topicFilter = '';
  bool _veteransOnly = false;

  Future<void> _addExperience() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const ExperienceFormPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = MockStore.instance;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppColors.textPrimary,
        title: const Text('انتقال تجربه'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addExperience,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'ثبت تجربه',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final topics = store.experienceTopics.toList()..sort();
          var experiences = store.experiencesByTopic(_topicFilter);
          if (_veteransOnly) {
            experiences = experiences.where((e) => e.isVeteran).toList();
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Text(
                  'نمایندگان باتجربه و ادوار قبل می‌توانند درس‌آموخته‌های عملی '
                  'خود را اینجا ثبت کنند تا نمایندگان تازه‌کار سریع‌تر جلو بروند.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                        height: 1.6,
                      ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 46,
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: FilterChip(
                        label: const Text('باتجربه‌ها'),
                        selected: _veteransOnly,
                        onSelected: (v) => setState(() => _veteransOnly = v),
                        selectedColor: AppColors.primary.withValues(alpha: 0.15),
                        checkmarkColor: AppColors.primary,
                      ),
                    ),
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
                          onSelected: (_) =>
                              setState(() => _topicFilter = topic),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: experiences.isEmpty
                    ? EmptyState(
                        icon: Icons.menu_book_outlined,
                        title: 'هنوز تجربه‌ای ثبت نشده',
                        subtitle: _veteransOnly
                            ? 'با خاموش کردن فیلتر «باتجربه‌ها» همه تجربه‌ها را ببینید، یا تجربه خود را ثبت کنید.'
                            : 'با دکمه «ثبت تجربه» اولین درس‌آموخته را اضافه کنید.',
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                        itemCount: experiences.length,
                        itemBuilder: (context, index) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _ExperienceCard(
                              experience: experiences[index],
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const FeatureImage(asset: ParlinkGlyphs.experienceTransfer, size: 40),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      experience.authorName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        if (experience.periodLabel.isNotEmpty)
                          experience.periodLabel,
                        experience.timeAgo,
                      ].join(' · '),
                      style: textTheme.labelSmall?.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              if (experience.isVeteran)
                Container(
                  margin: const EdgeInsets.only(left: 6),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFB45309).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'باتجربه',
                    style: textTheme.labelSmall?.copyWith(
                      color: const Color(0xFFB45309),
                      fontWeight: FontWeight.w800,
                      fontSize: 10,
                    ),
                  ),
                ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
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
                color: experience.likedByMe
                    ? AppColors.error
                    : AppColors.textMuted,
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
