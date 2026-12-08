import 'package:flutter/material.dart';
import 'package:parlink_representatives_web/core/theme/app_colors.dart';
import 'package:parlink_representatives_web/core/widgets/common.dart';
import 'package:parlink_representatives_web/domain/models/rep_field.dart';
import 'package:parlink_representatives_web/domain/store/mock_store.dart';

/// «حوزه من» — نماینده حوزه تخصصی خود را مشخص می‌کند؛ سپس گزارش‌های
/// مرکز پژوهش‌های همان حوزه و اخبار حوزه برایش می‌آید.
class RepFieldPage extends StatelessWidget {
  const RepFieldPage({super.key});

  Future<void> _openResearchForm(BuildContext context) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const _ResearchFeedbackFormPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = MockStore.instance;
    store.ensureFieldSynced();
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppColors.textPrimary,
        title: const Text('حوزه تخصصی من'),
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final domain = store.selectedDomain;
          final reports = store.fieldReports;
          final news = store.fieldNews;
          final feedback = store.researchFeedback;

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: [
              Text(
                'حوزه خود را انتخاب کنید',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                'گزارش‌های مرکز پژوهش‌ها و اخبار همین حوزه به‌طور خودکار برای شما می‌آید.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textMuted,
                      height: 1.6,
                    ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final candidate in RepFieldDomain.values)
                    ChoiceChip(
                      label: Text(candidate.label),
                      selected: candidate == domain,
                      onSelected: (_) => store.setFieldDomain(candidate),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              InfoCard(
                child: Row(
                  children: [
                    const Icon(Icons.info_outline_rounded, color: AppColors.textMuted, size: 18),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        domain.description,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                              height: 1.6,
                            ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              SectionHeader(
                title: 'ارتباط با مرکز پژوهش',
                actionLabel: 'ثبت پیام',
                onAction: () => _openResearchForm(context),
              ),
              const SizedBox(height: 8),
              Text(
                'پیشنهاد یا انتقاد خود را درباره گزارش‌ها و عملکرد مرکز پژوهش‌ها ثبت کنید. '
                'پیام‌ها برای تیم پارلینک و ادمین قابل مشاهده است.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textMuted,
                      height: 1.6,
                    ),
              ),
              const SizedBox(height: 10),
              GroupCard(
                padding: const EdgeInsets.all(14),
                onTap: () => _openResearchForm(context),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: const Icon(
                        Icons.mark_email_unread_outlined,
                        color: AppColors.primary,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'ارسال پیشنهاد یا انتقاد',
                            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'مرتبط با حوزه «${domain.label}»',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_left_rounded, color: AppColors.textMuted),
                  ],
                ),
              ),
              if (feedback.isNotEmpty) ...[
                const SizedBox(height: 12),
                for (final item in feedback.take(5)) ...[
                  _FeedbackCard(item: item),
                  const SizedBox(height: 10),
                ],
              ],
              const SizedBox(height: 12),
              SectionHeader(
                title: 'گزارش‌های مرکز پژوهش‌ها — ${domain.label}',
                actionLabel: '',
              ),
              const SizedBox(height: 10),
              for (final report in reports) ...[
                GroupCard(
                  padding: const EdgeInsets.all(14),
                  onTap: () => showToast(context, 'بازکردن «${report.documentLabel}» در نسخه دمو'),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: const Color(0xFF1B6FC2).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: const Icon(
                          Icons.description_rounded,
                          color: Color(0xFF1B6FC2),
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              report.title,
                              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              report.summary,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: AppColors.textSecondary,
                                    height: 1.6,
                                  ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${report.documentLabel} · ${report.dateLabel}',
                              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                    color: AppColors.textMuted,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],
              const SizedBox(height: 12),
              SectionHeader(
                title: 'اخبار حوزه — ${domain.label}',
                actionLabel: '',
              ),
              const SizedBox(height: 10),
              for (final item in news) ...[
                GroupCard(
                  padding: const EdgeInsets.all(14),
                  onTap: () => showToast(context, 'مشاهده خبر در نسخه دمو'),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.newspaper_rounded, size: 18, color: AppColors.primary),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              item.title,
                              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        item.summary,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                              height: 1.6,
                            ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${item.sourceName} · ${item.timeLabel}',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: AppColors.textMuted,
                            ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _FeedbackCard extends StatelessWidget {
  const _FeedbackCard({required this.item});

  final ResearchCenterFeedback item;

  @override
  Widget build(BuildContext context) {
    final isCriticism = item.kind == ResearchFeedbackKind.criticism;
    final color = isCriticism ? const Color(0xFFC2410C) : AppColors.primary;
    return GroupCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  item.kind.label,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: color,
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ),
              const Spacer(),
              Text(
                '${item.statusLabel} · ${item.createdAtLabel}',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: AppColors.textMuted,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            item.subject,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            item.body,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.6,
                ),
          ),
        ],
      ),
    );
  }
}

class _ResearchFeedbackFormPage extends StatefulWidget {
  const _ResearchFeedbackFormPage();

  @override
  State<_ResearchFeedbackFormPage> createState() =>
      _ResearchFeedbackFormPageState();
}

class _ResearchFeedbackFormPageState extends State<_ResearchFeedbackFormPage> {
  final _subjectController = TextEditingController();
  final _bodyController = TextEditingController();
  ResearchFeedbackKind _kind = ResearchFeedbackKind.suggestion;
  bool _saving = false;

  @override
  void dispose() {
    _subjectController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final subject = _subjectController.text.trim();
    final body = _bodyController.text.trim();
    if (subject.isEmpty) {
      showToast(context, 'عنوان را وارد کنید.');
      return;
    }
    if (body.length < 10) {
      showToast(context, 'متن پیام را کامل‌تر بنویسید.');
      return;
    }
    setState(() => _saving = true);
    final item = await MockStore.instance.submitResearchFeedback(
      kind: _kind,
      subject: subject,
      body: body,
    );
    if (!mounted) return;
    showToast(context, '«${item.subject}» ثبت شد.');
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final domain = MockStore.instance.selectedDomain;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppColors.textPrimary,
        title: const Text('پیام به مرکز پژوهش'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          InfoCard(
            child: Text(
              'پیام شما برای حوزه «${domain.label}» ثبت می‌شود و در پنل ادمین قابل مشاهده است.',
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
                height: 1.6,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'نوع پیام',
            style: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final kind in ResearchFeedbackKind.values)
                ChoiceChip(
                  label: Text(kind.label),
                  selected: _kind == kind,
                  onSelected: (_) => setState(() => _kind = kind),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'عنوان *',
            style: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _subjectController,
            decoration: const InputDecoration(
              hintText: 'مثلاً: نیاز به گزارش درباره تعرفه برق روستایی',
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'متن پیشنهاد یا انتقاد *',
            style: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _bodyController,
            maxLines: 7,
            decoration: const InputDecoration(
              hintText: 'جزئیات، زمینه و انتظار خود از مرکز پژوهش‌ها…',
            ),
          ),
          const SizedBox(height: 22),
          SizedBox(
            height: 52,
            child: FilledButton(
              onPressed: _saving ? null : _save,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: _saving
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      'ثبت و ارسال',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
