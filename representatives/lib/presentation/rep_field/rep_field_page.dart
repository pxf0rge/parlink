import 'package:flutter/material.dart';
import 'package:parlink_representatives/core/theme/app_colors.dart';
import 'package:parlink_representatives/core/widgets/common.dart';
import 'package:parlink_representatives/domain/models/rep_field.dart';
import 'package:parlink_representatives/domain/store/mock_store.dart';

/// «حوزه من» — نماینده حوزه تخصصی خود را مشخص می‌کند؛ سپس گزارش‌های
/// مرکز پژوهش‌های همان حوزه و اخبار حوزه برایش می‌آید.
class RepFieldPage extends StatelessWidget {
  const RepFieldPage({super.key});

  Future<void> _openResearchForm(BuildContext context) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const _ResearchFeedbackFormPage()),
    );
  }

  void _showTextDetailSheet(
    BuildContext context, {
    required String title,
    required String subtitle,
    required String body,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.55,
        maxChildSize: 0.9,
        minChildSize: 0.35,
        builder: (context, controller) => ListView(
          controller: controller,
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.divider,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    height: 1.5,
                  ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: AppColors.textMuted,
                  ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Divider(height: 1, color: AppColors.divider),
            ),
            SelectableText(
              body.isEmpty ? 'توضیحات تکمیلی ثبت نشده است.' : body,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.8,
                  ),
            ),
          ],
        ),
      ),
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

          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: store.refreshFieldFromServer,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppColors.primary.withValues(alpha: 0.1),
                        AppColors.backgroundAccent,
                      ],
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                    ),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.workspace_premium_outlined,
                              color: AppColors.primaryDark,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'حوزه تخصصی خود را انتخاب کنید',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleSmall
                                      ?.copyWith(fontWeight: FontWeight.w800),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'گزارش‌های مرکز پژوهش‌ها و اخبار مرتبط به‌صورت خودکار نمایش داده می‌شوند.',
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelSmall
                                      ?.copyWith(
                                        color: AppColors.textSecondary,
                                        height: 1.5,
                                      ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final candidate in RepFieldDomain.values)
                            ChoiceChip(
                              label: Text(candidate.label),
                              selected: candidate == domain,
                              selectedColor:
                                  AppColors.primary.withValues(alpha: 0.16),
                              checkmarkColor: AppColors.primaryDark,
                              labelStyle: TextStyle(
                                fontWeight: candidate == domain
                                    ? FontWeight.w800
                                    : FontWeight.w500,
                                color: candidate == domain
                                    ? AppColors.primaryDark
                                    : AppColors.textPrimary,
                              ),
                              onSelected: (_) => store.setFieldDomain(candidate),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.surface.withValues(alpha: 0.85),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.info_outline_rounded,
                              color: AppColors.primaryDark,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                domain.description,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      color: AppColors.textSecondary,
                                      height: 1.55,
                                    ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                SectionHeader(
                  title: 'ارتباط با مرکز پژوهش',
                  actionLabel: 'ثبت پیام جدید',
                  onAction: () => _openResearchForm(context),
                ),
                const SizedBox(height: 8),
                GroupCard(
                  padding: const EdgeInsets.all(14),
                  onTap: () => _openResearchForm(context),
                  child: Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.mark_email_unread_outlined,
                          color: AppColors.primaryDark,
                          size: 23,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'ارسال پیشنهاد یا انتقاد به مرکز پژوهش‌ها',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'حوزه فعال: «${domain.label}» · ثبت مستقیم برای کارشناسان',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: AppColors.textSecondary),
                            ),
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
                if (feedback.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  for (final item in feedback.take(5)) ...[
                    _FeedbackCard(item: item),
                    const SizedBox(height: 10),
                  ],
                ],
                const SizedBox(height: 14),
                SectionHeader(
                  title: 'گزارش‌های مرکز پژوهش‌ها — ${domain.label}',
                  actionLabel: '',
                ),
                const SizedBox(height: 10),
                if (reports.isEmpty)
                  const InfoCard(
                    child: Row(
                      children: [
                        Icon(
                          Icons.description_outlined,
                          color: AppColors.textMuted,
                          size: 20,
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'هنوز گزارشی برای این حوزه تخصصی ثبت نشده است.',
                            style: TextStyle(color: AppColors.textSecondary),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  for (final report in reports) ...[
                    GroupCard(
                      padding: const EdgeInsets.all(14),
                      onTap: () => _showTextDetailSheet(
                        context,
                        title: report.title,
                        subtitle:
                            '${report.documentLabel} · ${report.dateLabel}',
                        body: report.summary,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: const Color(0xFF1B6FC2)
                                  .withValues(alpha: 0.1),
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
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleSmall
                                      ?.copyWith(fontWeight: FontWeight.w800),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  report.summary,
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
                                const SizedBox(height: 6),
                                Text(
                                  '${report.documentLabel} · ${report.dateLabel}',
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelSmall
                                      ?.copyWith(color: AppColors.textMuted),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                const SizedBox(height: 14),
                SectionHeader(
                  title: 'اخبار حوزه — ${domain.label}',
                  actionLabel: '',
                ),
                const SizedBox(height: 10),
                if (news.isEmpty)
                  const InfoCard(
                    child: Row(
                      children: [
                        Icon(
                          Icons.newspaper_outlined,
                          color: AppColors.textMuted,
                          size: 20,
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'هنوز خبری برای این حوزه تخصصی منتشر نشده است.',
                            style: TextStyle(color: AppColors.textSecondary),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  for (final item in news) ...[
                    GroupCard(
                      padding: const EdgeInsets.all(14),
                      onTap: () => _showTextDetailSheet(
                        context,
                        title: item.title,
                        subtitle: '${item.sourceName} · ${item.timeLabel}',
                        body: item.summary,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.newspaper_rounded,
                                size: 18,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  item.title,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleSmall
                                      ?.copyWith(fontWeight: FontWeight.w800),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            item.summary,
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(
                                  color: AppColors.textSecondary,
                                  height: 1.6,
                                ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${item.sourceName} · ${item.timeLabel}',
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(color: AppColors.textMuted),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
              ],
            ),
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
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.primary.withValues(alpha: 0.09),
                  AppColors.backgroundAccent,
                ],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.18),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.biotech_outlined,
                    color: AppColors.primaryDark,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'پیام شما برای حوزه «${domain.label}» ثبت می‌شود و مستقیم برای تیم پژوهشی و ادمین قابل مشاهده است.',
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                      height: 1.6,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          GroupCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'نوع پیام',
                  style: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final kind in ResearchFeedbackKind.values)
                      ChoiceChip(
                        label: Text(kind.label),
                        selected: _kind == kind,
                        selectedColor: AppColors.primary.withValues(alpha: 0.16),
                        checkmarkColor: AppColors.primaryDark,
                        labelStyle: TextStyle(
                          fontWeight: _kind == kind ? FontWeight.w800 : FontWeight.w500,
                          color: _kind == kind ? AppColors.primaryDark : AppColors.textPrimary,
                        ),
                        onSelected: (_) => setState(() => _kind = kind),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  'عنوان *',
                  style: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _subjectController,
                  decoration: InputDecoration(
                    hintText: 'مثلاً: نیاز به گزارش درباره تعرفه برق روستایی',
                    filled: true,
                    fillColor: AppColors.background,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'متن پیشنهاد یا انتقاد *',
                  style: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _bodyController,
                  maxLines: 6,
                  decoration: InputDecoration(
                    hintText: 'جزئیات، زمینه و انتظار خود از مرکز پژوهش‌ها…',
                    filled: true,
                    fillColor: AppColors.background,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 52,
            child: FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.send_rounded, size: 18),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              label: const Text(
                'ثبت و ارسال به مرکز پژوهش',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
