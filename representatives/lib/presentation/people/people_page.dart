import 'package:flutter/material.dart';
import 'package:parlink_representatives/core/theme/app_colors.dart';
import 'package:parlink_representatives/core/utils/persian_digits.dart';
import 'package:parlink_representatives/core/widgets/common.dart';
import 'package:parlink_representatives/core/widgets/parl_avatar.dart';
import 'package:parlink_representatives/core/widgets/status_chip.dart';
import 'package:parlink_representatives/domain/enums.dart';
import 'package:parlink_representatives/domain/models/citizen_request.dart';
import 'package:parlink_representatives/domain/models/rep_contact_request.dart';
import 'package:parlink_representatives/domain/models/message.dart';
import 'package:parlink_representatives/domain/models/suggestion.dart';
import 'package:parlink_representatives/domain/store/mock_store.dart';
import 'package:parlink_representatives/presentation/contact_requests/contact_requests_page.dart';
import 'package:parlink_representatives/presentation/contact_requests/rep_contact_request_detail_page.dart';
import 'package:parlink_representatives/presentation/housing/housing_management_page.dart';
import 'package:parlink_representatives/presentation/media_requests/media_requests_page.dart';
import 'package:parlink_representatives/presentation/messages/conversation_page.dart';
import 'package:parlink_representatives/presentation/messages/conversation_tile.dart';
import 'package:parlink_representatives/presentation/people/request_detail_page.dart';
import 'package:parlink_representatives/presentation/people/suggestion_detail_page.dart';
import 'package:parlink_representatives/presentation/support_desk/support_desk_page.dart';
import 'package:parlink_representatives/domain/models/support_desk.dart';

class _Filter {
  const _Filter(this.kind, this.label);

  final PeopleKind? kind;
  final String label;
}

const _filters = <_Filter>[
  _Filter(null, 'همه'),
  _Filter(PeopleKind.conversation, 'پیام‌ها'),
  _Filter(PeopleKind.media, 'رسانه‌ها'),
  _Filter(PeopleKind.contact, 'ارتباط'),
  _Filter(PeopleKind.support, 'حمایتی'),
  _Filter(PeopleKind.suggestion, 'پیشنهادها'),
];

/// ترتیب دسته‌بندی درخواست‌های ارتباط (هم‌تراز با اپ شهروندان).
const _contactSubjectOrder = <String>[
  'درخواست ملاقات',
  'پیگیری یک مسئله',
  'درخواست مشاوره',
  'ارائه گزارش',
  'سایر',
];

/// «مردم» — صندوق یکپارچه تعاملات (درخواست، پیام، رسانه، ارتباط، پیشنهاد).
class PeoplePage extends StatefulWidget {
  const PeoplePage({super.key, this.initialFilter});

  final PeopleKind? initialFilter;

  @override
  State<PeoplePage> createState() => _PeoplePageState();
}

class _PeoplePageState extends State<PeoplePage> {
  final _searchController = TextEditingController();
  late PeopleKind? _selected = widget.initialFilter;
  String _query = '';
  bool _ready = false;
  bool _refreshing = false;

  @override
  void initState() {
    super.initState();
    MockStore.instance.ensureSupportSynced();
    Future<void>.delayed(const Duration(milliseconds: 320), () {
      if (mounted) setState(() => _ready = true);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _onRefresh() async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    try {
      await MockStore.instance.refreshPeopleHub();
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  void _push(Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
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
        title: const Text('مردم'),
        actions: [
          IconButton(
            tooltip: 'به‌روزرسانی',
            onPressed: _refreshing ? null : _onRefresh,
            icon: _refreshing
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh_rounded),
          ),
          if (_selected == PeopleKind.media)
            TextButton(
              onPressed: () => _push(const MediaRequestsPage()),
              child: const Text('نمای کامل'),
            )
          else if (_selected == PeopleKind.contact)
            TextButton(
              onPressed: () => _push(const ContactRequestsPage()),
              child: const Text('نمای کامل'),
            )
          else if (_selected == PeopleKind.support) ...[
            IconButton(
              tooltip: 'مسکن‌ها',
              onPressed: () => _push(const HousingManagementPage()),
              icon: const Icon(Icons.home_work_outlined),
            ),
            TextButton(
              onPressed: () => _push(const SupportDeskPage()),
              child: const Text('نمای کامل'),
            ),
          ]
          else
            TextButton.icon(
              onPressed: _searchController.text.isEmpty
                  ? null
                  : () {
                      _searchController.clear();
                      setState(() => _query = '');
                    },
              icon: const Icon(Icons.close_rounded, size: 18),
              label: const Text('پاک کردن'),
            ),
        ],
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          if (!_ready) {
            return const Center(child: CircularProgressIndicator());
          }
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: TextField(
                  controller: _searchController,
                  onChanged: (value) => setState(() => _query = value.trim()),
                  decoration: InputDecoration(
                    hintText: 'جست‌وجو در نام شهروند، موضوع یا متن…',
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: AppColors.textMuted,
                    ),
                    filled: true,
                    fillColor: AppColors.surface,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                  ),
                ),
              ),
              _FilterChips(
                selected: _selected,
                onSelect: (kind) => setState(() => _selected = kind),
              ),
              const SizedBox(height: 4),
              Expanded(
                child: RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: _onRefresh,
                  child: _buildList(store),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  bool _matches(String value) {
    if (_query.isEmpty) return true;
    return value.contains(_query);
  }

  Widget _buildList(MockStore store) {
    final showRequests = _selected == null ||
        _selected == PeopleKind.request ||
        _selected == PeopleKind.followUp;
    final showSuggestions = _selected == null ||
        _selected == PeopleKind.suggestion ||
        _selected == PeopleKind.followUp;
    final showConversations =
        _selected == null || _selected == PeopleKind.conversation;
    final showMedia = _selected == null || _selected == PeopleKind.media;
    final showContact = _selected == null || _selected == PeopleKind.contact;
    final showSupport = _selected == null || _selected == PeopleKind.support;

    final requests = showRequests
        ? store.requests.where((r) {
            if (_selected == PeopleKind.followUp) {
              return r.status == RequestStatus.following ||
                  r.status == RequestStatus.reviewing;
            }
            return true;
          }).where((r) =>
            _matches(r.citizen.fullName) ||
            _matches(r.title) ||
            _matches(r.description)).toList()
        : <CitizenRequest>[];

    final suggestions = showSuggestions
        ? store.suggestions.where((s) {
            if (_selected == PeopleKind.followUp) {
              return s.status == SuggestionStatus.reviewing;
            }
            return true;
          }).where((s) =>
            _matches(s.citizen.fullName) ||
            _matches(s.title) ||
            _matches(s.description)).toList()
        : <Suggestion>[];

    final conversations = showConversations
        ? store.conversations
            .where((c) =>
                _matches(c.citizen.fullName) || _matches(c.lastMessage))
            .toList()
        : const [];

    final media = showMedia
        ? store.mediaInterviews
            .where((m) =>
                _matches(m.mediaName) ||
                _matches(m.subject) ||
                _matches(m.mediaTypeLabel))
            .toList()
        : const [];

    final contacts = showContact
        ? store.contactRequests
            .where((c) =>
                _matches(c.citizen.fullName) ||
                _matches(c.subject) ||
                _matches(c.description))
            .toList()
        : <RepContactRequest>[];

    final support = showSupport
        ? store.supportRequests
            .where((r) => r.status != SupportDeskStatus.submitted)
            .where((r) =>
                _matches(r.citizenName) ||
                _matches(r.trackingCode) ||
                _matches(r.resourceTitle) ||
                _matches(r.city) ||
                _matches(r.category.label))
            .toList()
        : const [];

    final total = requests.length +
        suggestions.length +
        conversations.length +
        media.length +
        contacts.length +
        support.length;

    if (total == 0) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.45,
            child: EmptyState(
              icon: Icons.search_off_rounded,
              title: 'نتیجه‌ای یافت نشد',
              subtitle: _query.isEmpty
                  ? 'در این بخش هنوز موردی ثبت نشده است.'
                  : 'عبارت «$_query» در هیچ‌یک از بخش‌ها پیدا نشد.',
              actionLabel: _query.isEmpty ? null : 'پاک کردن جست‌وجو',
              onAction: () {
                _searchController.clear();
                setState(() => _query = '');
              },
            ),
          ),
        ],
      );
    }

    final children = <Widget>[];

    final unreadConversations =
        conversations.where((c) => c.unread > 0).toList();
    final readConversations =
        conversations.where((c) => c.unread == 0).toList();

    // ۱. پیام‌های خوانده‌نشده (در نمای همه در اولویت اول لیست نمایش داده می‌شوند)
    if (_selected == null && unreadConversations.isNotEmpty) {
      children.add(const _SectionSpacer(title: 'پیام‌های خوانده‌نشده'));
      for (var i = 0; i < unreadConversations.length; i++) {
        children.add(
          ConversationTile(
            conversation: unreadConversations[i],
            tintIndex: i + 1,
            showDivider: i < unreadConversations.length - 1 ||
                requests.isNotEmpty ||
                readConversations.isNotEmpty ||
                media.isNotEmpty ||
                contacts.isNotEmpty ||
                support.isNotEmpty ||
                suggestions.isNotEmpty,
            onTap: () => _push(
              ConversationPage(conversationId: unreadConversations[i].id),
            ),
          ),
        );
      }
    }

    // ۲. درخواست‌های مردم (موارد جدید و در حال بررسی در ابتدا)
    if (requests.isNotEmpty) {
      if (_selected == null) {
        children.add(const _SectionSpacer(title: 'درخواست‌های مردم'));
      }
      for (var i = 0; i < requests.length; i++) {
        children.add(
          _RequestCard(
            request: requests[i],
            showDivider: true,
            onTap: () => _push(RequestDetailPage(requestId: requests[i].id)),
          ),
        );
      }
    }

    // ۳. گفتگوها
    // در تب اختصاصی پیام‌ها، همه پیام‌ها (خوانده‌نشده‌ها در بالا) لیست می‌شوند.
    // در تب «همه»، پیام‌های خوانده‌شده نمایش می‌یابند تا با بخش بالای صفحه تکرار نشوند.
    final convsToDisplay = _selected == PeopleKind.conversation
        ? conversations
        : (_selected == null && unreadConversations.isNotEmpty
            ? readConversations
            : (_selected == null ? conversations : const <Conversation>[]));

    if (convsToDisplay.isNotEmpty) {
      if (_selected == null) {
        children.add(
          _SectionSpacer(
            title: unreadConversations.isNotEmpty ? 'سایر پیام‌ها' : 'پیام‌ها',
          ),
        );
      }
      for (var i = 0; i < convsToDisplay.length; i++) {
        children.add(
          ConversationTile(
            conversation: convsToDisplay[i],
            tintIndex: i + 1,
            showDivider: i < convsToDisplay.length - 1 ||
                media.isNotEmpty ||
                contacts.isNotEmpty ||
                support.isNotEmpty ||
                suggestions.isNotEmpty,
            onTap: () => _push(
              ConversationPage(conversationId: convsToDisplay[i].id),
            ),
          ),
        );
      }
    }

    if (media.isNotEmpty) {
      if (_selected == null) {
        children.add(const _SectionSpacer(title: 'رسانه‌ها'));
      }
      for (final item in media) {
        children.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: MediaRequestCard(request: item),
          ),
        );
      }
    }

    if (contacts.isNotEmpty) {
      final contactFilter = _selected == PeopleKind.contact;
      if (!contactFilter) {
        children.add(const _SectionSpacer(title: 'درخواست ارتباط'));
      }
      _appendContactGroups(
        children,
        contacts,
        groupBySubject: contactFilter,
      );
    }

    if (support.isNotEmpty) {
      if (_selected == null) {
        children.add(const _SectionSpacer(title: 'حمایتی'));
      }
      for (final item in support) {
        children.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: SupportRequestCard(request: item),
          ),
        );
      }
    }

    if (suggestions.isNotEmpty) {
      if (_selected == null) {
        children.add(const _SectionSpacer(title: 'پیشنهادهای مردمی'));
      }
      for (var i = 0; i < suggestions.length; i++) {
        children.add(
          _SuggestionCard(
            suggestion: suggestions[i],
            showDivider: i < suggestions.length - 1,
            onTap: () =>
                _push(SuggestionDetailPage(suggestionId: suggestions[i].id)),
          ),
        );
      }
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: children,
    );
  }

  /// گروه‌بندی درخواست‌های ارتباط بر اساس موضوع (ملاقات، مشاوره، …).
  void _appendContactGroups(
    List<Widget> children,
    List<RepContactRequest> contacts, {
    required bool groupBySubject,
  }) {
    if (!groupBySubject) {
      for (final item in contacts) {
        children.add(_contactCard(item));
      }
      return;
    }

    final grouped = <String, List<RepContactRequest>>{};
    for (final item in contacts) {
      final key = _normalizeContactSubject(item.subject);
      (grouped[key] ??= <RepContactRequest>[]).add(item);
    }

    for (final subject in _contactSubjectOrder) {
      final items = grouped.remove(subject);
      if (items == null || items.isEmpty) continue;
      children.add(_SectionSpacer(title: subject));
      for (final item in items) {
        children.add(_contactCard(item));
      }
    }
    // موضوعات ناشناخته — در انتها
    for (final entry in grouped.entries) {
      if (entry.value.isEmpty) continue;
      children.add(_SectionSpacer(title: entry.key));
      for (final item in entry.value) {
        children.add(_contactCard(item));
      }
    }
  }

  String _normalizeContactSubject(String raw) {
    final subject = raw.trim();
    if (subject.isEmpty) return 'سایر';
    for (final known in _contactSubjectOrder) {
      if (subject == known) return known;
    }
    // تطبیق جزئی برای داده‌های قدیمی/متغیر
    if (subject.contains('ملاقات')) return 'درخواست ملاقات';
    if (subject.contains('مشاوره')) return 'درخواست مشاوره';
    if (subject.contains('مسئله') || subject.contains('پیگیری')) {
      return 'پیگیری یک مسئله';
    }
    if (subject.contains('گزارش')) return 'ارائه گزارش';
    return subject;
  }

  Widget _contactCard(RepContactRequest item) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: ContactRequestCard(
        request: item,
        onTap: () => _push(
          RepContactRequestDetailPage(requestId: item.id),
        ),
      ),
    );
  }
}

class _SectionSpacer extends StatelessWidget {
  const _SectionSpacer({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 18, 4, 10),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}

class _FilterChips extends StatelessWidget {
  const _FilterChips({required this.selected, required this.onSelect});

  final PeopleKind? selected;
  final ValueChanged<PeopleKind?> onSelect;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
        itemCount: _filters.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final filter = _filters[index];
          final isActive = filter.kind == selected;
          return Material(
            color: isActive ? AppColors.primary : AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(999),
              side: BorderSide(
                color: isActive
                    ? AppColors.primary
                    : AppColors.border.withValues(alpha: 0.8),
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => onSelect(filter.kind),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                child: Text(
                  filter.label,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: isActive
                            ? Colors.white
                            : AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                        fontSize: 12.5,
                      ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// کارت درخواست شهروند.
class _RequestCard extends StatelessWidget {
  const _RequestCard({
    required this.request,
    required this.showDivider,
    required this.onTap,
  });

  final CitizenRequest request;
  final bool showDivider;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = requestStatusColors(request.status);

    return Column(
      children: [
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ParlAvatar(
                    initials: request.citizen.initials,
                    size: 46,
                    tintIndex: 1,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                request.citizen.fullName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            StatusChip(
                              label: request.status.label,
                              colors: colors,
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          request.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary,
                            fontSize: 12.5,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${request.citizen.city} · ${request.category} · ${request.timeAgo}',
                          style: textTheme.labelSmall?.copyWith(
                            color: AppColors.textMuted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Padding(
                    padding: EdgeInsets.only(top: 6),
                    child: Icon(
                      Icons.chevron_left_rounded,
                      color: AppColors.textMuted,
                      size: 20,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (showDivider)
          const Divider(height: 1, color: AppColors.divider),
      ],
    );
  }
}

/// کارت پیشنهاد مردمی.
class _SuggestionCard extends StatelessWidget {
  const _SuggestionCard({
    required this.suggestion,
    required this.showDivider,
    required this.onTap,
  });

  final Suggestion suggestion;
  final bool showDivider;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = suggestionStatusColors(suggestion.status);

    return Column(
      children: [
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ParlAvatar(
                    initials: suggestion.citizen.initials,
                    size: 46,
                    tintIndex: 3,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                suggestion.citizen.fullName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            StatusChip(
                              label: suggestion.status.label,
                              colors: colors,
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          suggestion.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary,
                            fontSize: 12.5,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Icon(
                              Icons.thumb_up_alt_outlined,
                              size: 12,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              toPersianNumber(suggestion.votes),
                              style: textTheme.labelSmall?.copyWith(
                                color: AppColors.primary,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '${suggestion.citizen.city} · ${suggestion.category} · ${suggestion.timeAgo}',
                                style: textTheme.labelSmall?.copyWith(
                                  color: AppColors.textMuted,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Padding(
                    padding: EdgeInsets.only(top: 6),
                    child: Icon(
                      Icons.chevron_left_rounded,
                      color: AppColors.textMuted,
                      size: 20,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (showDivider)
          const Divider(height: 1, color: AppColors.divider),
      ],
    );
  }
}
