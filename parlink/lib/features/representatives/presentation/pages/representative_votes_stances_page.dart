import 'package:flutter/material.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/utils/persian_digits.dart';
import 'package:parlink/core/widgets/parlink_icons.dart';
import 'package:parlink/features/representatives/data/representatives_repository.dart';
import 'package:parlink/features/representatives/domain/models/rep_vote_stance.dart';

/// صفحه «آرا و مواضع» نماینده — مطابق طراحی صفحه عمومی.
class RepresentativeVotesStancesPage extends StatefulWidget {
  const RepresentativeVotesStancesPage({
    required this.representativeName,
    required this.repUserId,
    this.districtLabel,
    this.domainLabel,
    super.key,
  });

  final String representativeName;
  final int repUserId;
  final String? districtLabel;
  final String? domainLabel;

  @override
  State<RepresentativeVotesStancesPage> createState() =>
      _RepresentativeVotesStancesPageState();
}

class _RepresentativeVotesStancesPageState
    extends State<RepresentativeVotesStancesPage> {
  final _repo = RepresentativesRepository();
  final _search = TextEditingController();
  String _filter = 'all';
  List<RepVoteStance> _items = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await _repo.fetchVotesStances(
        widget.repUserId,
        type: _filter == 'all' ? null : _filter,
        query: _search.text.trim(),
      );
      if (!mounted) return;
      setState(() {
        _items = items;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'بارگذاری آرا و مواضع ناموفق بود.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final district = (widget.districtLabel ?? '').trim();
    final domain = (widget.domainLabel ?? '').trim();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('آرا و مواضع'),
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.primaryDark,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: AppColors.primary.withValues(
                        alpha: 0.14,
                      ),
                      child: Text(
                        widget.representativeName.isEmpty
                            ? 'ن'
                            : String.fromCharCode(
                                widget.representativeName.runes.first,
                              ),
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          color: AppColors.primaryDark,
                          fontSize: 20,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  widget.representativeName,
                                  style: textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.primaryDark,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.verified_rounded,
                                size: 18,
                                color: AppColors.primary,
                              ),
                            ],
                          ),
                          if (district.isNotEmpty)
                            Text(
                              district,
                              style: textTheme.bodySmall?.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (domain.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          ParlinkIcons.people,
                          size: 14,
                          color: AppColors.primaryDark,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          domain,
                          style: textTheme.labelMedium?.copyWith(
                            color: AppColors.primaryDark,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                Text(
                  'رأی ثبت‌شده و اظهارنظر نماینده را با منبع ببینید.',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _search,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _load(),
                  decoration: InputDecoration(
                    hintText: 'جستجوی موضوع',
                    prefixIcon: const Icon(Icons.search_rounded),
                    filled: true,
                    fillColor: Colors.white,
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
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: [
                    _FilterChip(
                      label: 'همه',
                      selected: _filter == 'all',
                      onTap: () {
                        setState(() => _filter = 'all');
                        _load();
                      },
                    ),
                    _FilterChip(
                      label: 'آرا',
                      selected: _filter == 'vote',
                      onTap: () {
                        setState(() => _filter = 'vote');
                        _load();
                      },
                    ),
                    _FilterChip(
                      label: 'مواضع',
                      selected: _filter == 'stance',
                      onTap: () {
                        setState(() => _filter = 'stance');
                        _load();
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(_error!, textAlign: TextAlign.center),
                          const SizedBox(height: 12),
                          FilledButton(
                            onPressed: _load,
                            child: const Text('تلاش مجدد'),
                          ),
                        ],
                      ),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _load,
                    child: _items.isEmpty
                        ? ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            children: const [
                              SizedBox(height: 80),
                              Center(
                                child: Text(
                                  'هنوز رأی یا موضعی ثبت نشده است.',
                                  style: TextStyle(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                            itemCount: _items.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 10),
                            itemBuilder: (context, i) =>
                                _VoteStanceCard(item: _items[i]),
                          ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primaryDark : const Color(0xFFE8F1F0),
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : AppColors.primaryDark,
              fontWeight: FontWeight.w800,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }
}

class _VoteStanceCard extends StatelessWidget {
  const _VoteStanceCard({required this.item});

  final RepVoteStance item;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isUnavailable = item.voteResult == 'unavailable';
    final resultColor = switch (item.voteResult) {
      'for' => const Color(0xFF1B8A5A),
      'against' => const Color(0xFFC0392B),
      'unavailable' => AppColors.textMuted,
      _ => AppColors.primary,
    };

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                item.isVote
                    ? Icons.how_to_vote_outlined
                    : Icons.chat_bubble_outline,
                size: 18,
                color: AppColors.primaryDark,
              ),
              const SizedBox(width: 6),
              Text(
                item.typeLabel,
                style: textTheme.labelMedium?.copyWith(
                  color: AppColors.primaryDark,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Spacer(),
              if (item.isVote)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: resultColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isUnavailable
                            ? Icons.remove_rounded
                            : Icons.check_circle_outline,
                        size: 14,
                        color: resultColor,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        item.voteResultLabel,
                        style: textTheme.labelSmall?.copyWith(
                          color: resultColor,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            item.title,
            style: textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w900,
              color: AppColors.primaryDark,
            ),
          ),
          if ((item.body ?? '').trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              item.body!.trim(),
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ),
          ],
          if ((item.stageLabel ?? '').trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'مرحله: ${toPersianDigits(item.stageLabel!)}',
              style: textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
            ),
          ],
          if ((item.sourceLabel ?? '').trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'منبع: ${item.sourceLabel}',
              style: textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
            ),
          ],
          if ((item.actionLabel ?? '').trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                item.actionLabel!,
                style: textTheme.labelMedium?.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
