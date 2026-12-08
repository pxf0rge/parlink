import 'package:flutter/material.dart';

import 'package:parlink_representatives/core/theme/app_colors.dart';

import 'package:parlink_representatives/core/utils/persian_digits.dart';

import 'package:parlink_representatives/core/widgets/feature_image.dart';

import 'package:parlink_representatives/core/widgets/parl_avatar.dart';

import 'package:parlink_representatives/domain/enums.dart';

import 'package:parlink_representatives/domain/session_role.dart';

import 'package:parlink_representatives/domain/store/mock_store.dart';

import 'package:parlink_representatives/presentation/activities/rep_activity_report_compose_page.dart';

import 'package:parlink_representatives/presentation/executive_agencies/executive_agencies_page.dart';

import 'package:parlink_representatives/presentation/housing/housing_management_page.dart';

import 'package:parlink_representatives/presentation/law_explorer/law_explorer_page.dart';

import 'package:parlink_representatives/presentation/notifications/notifications_page.dart';

import 'package:parlink_representatives/presentation/office_training/office_training_page.dart';

import 'package:parlink_representatives/presentation/people/people_page.dart';

import 'package:parlink_representatives/presentation/app_shell.dart';

import 'package:parlink_representatives/presentation/public_page/rep_public_page.dart';

import 'package:parlink_representatives/presentation/rep_field/rep_field_page.dart';

import 'package:parlink_representatives/presentation/rep_space/rep_space_page.dart';

import 'package:parlink_representatives/presentation/virtual_sessions/virtual_sessions_page.dart';

import 'package:parlink_representatives/presentation/meetings/rep_meetings_page.dart';

import 'package:parlink_representatives/presentation/research_reports/research_reports_analytics_page.dart';

import 'package:parlink_representatives/presentation/suggestions/rep_suggestions_inbox_page.dart';

import 'package:parlink_representatives/presentation/scoreboard/representative_scoreboard_page.dart';
import 'package:parlink_representatives/presentation/ai_assistant/ai_assistant_hub_page.dart';



class HomePage extends StatelessWidget {

  const HomePage({super.key});



  static const _quickItems = <_QuickItem>[

    _QuickItem('peopleHub', 'صندوق مردم'),

    _QuickItem('repMeetings', 'ملاقات‌های مردمی'),

    _QuickItem('repSuggestions', 'پیشنهادهای مردمی'),

    _QuickItem('newActivity', 'ثبت فعالیت'),

    _QuickItem('virtualSession', 'جلسات مجازی'),

    _QuickItem('repSpace', 'فضای نمایندگان'),

    _QuickItem('lawExplorer', 'قوانین هوشمند'),

    _QuickItem('myField', 'حوزه تخصصی'),

    _QuickItem('publicPage', 'صفحه عمومی'),

    _QuickItem('housing', 'مسکن‌ها'),

    _QuickItem('officeTraining', 'آموزش دفتر'),

    _QuickItem('executiveAgencies', 'دستگاه‌های اجرایی'),

    _QuickItem('researchReports', 'مرکز پژوهش‌ها (فراوانی)'),

    _QuickItem('repScoreboard', 'امتیازات و مدال‌ها'),
    _QuickItem('aiAssistant', 'دستیار هوش مصنوعی و اخبار'),

  ];



  void _open(BuildContext context, String key) {

    if (!MockStore.instance.canAccess(key)) {

      ScaffoldMessenger.of(context)

        ..hideCurrentSnackBar()

        ..showSnackBar(

          const SnackBar(content: Text('این بخش فقط برای نماینده در دسترس است.')),

        );

      return;

    }

    switch (key) {

      case 'peopleHub':

      case 'requests':

      case 'messages':

      case 'mediaRequests':

      case 'supportDesk':

        _push(context, PeoplePage(

          initialFilter: switch (key) {

            'messages' => PeopleKind.conversation,

            'mediaRequests' => PeopleKind.media,

            'requests' => PeopleKind.request,

            'supportDesk' => PeopleKind.support,

            _ => null,

          },

        ));

      case 'newActivity':

        _push(context, const RepActivityReportComposePage());

      case 'repSpace':

        _push(context, const RepSpacePage());

      case 'lawExplorer':

        _push(context, const LawExplorerPage());

      case 'myField':

        _push(context, const RepFieldPage());

      case 'publicPage':

        _push(context, const RepPublicPage());

      case 'housing':

        _push(context, const HousingManagementPage());

      case 'officeTraining':

        _push(context, const OfficeTrainingPage());

      case 'executiveAgencies':

        _push(context, const ExecutiveAgenciesPage());

      case 'virtualSession':

        _push(context, const VirtualSessionsPage());

      case 'repMeetings':

        _push(context, const RepMeetingsPage());

      case 'repSuggestions':

        _push(context, const RepSuggestionsInboxPage());

      case 'researchReports':

        _push(context, const ResearchReportsAnalyticsPage());

      case 'repScoreboard':

        _push(context, const RepresentativeScoreboardPage());
      case 'aiAssistant':
        _push(context, const AiAssistantHubPage());

    }

  }



  void _push(BuildContext context, Widget page) {

    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));

  }



  @override

  Widget build(BuildContext context) {

    final store = MockStore.instance;



    return Scaffold(

      backgroundColor: AppColors.background,

      body: SafeArea(

        bottom: false,

        child: ListenableBuilder(

          listenable: store,

          builder: (context, _) {

            final rep = store.representative;

            final role = store.sessionRole;

            final district = rep.district.trim().isEmpty ? 'حوزه من' : rep.district;

            final quickItems = _quickItems

                .where((item) => store.canAccess(item.key))

                .toList();



            return CustomScrollView(

              physics: const AlwaysScrollableScrollPhysics(

                parent: ClampingScrollPhysics(),

              ),

              slivers: [

                SliverToBoxAdapter(

                  child: Padding(

                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),

                    child: _HomeHeader(

                      repName: rep.greetingName.isEmpty

                          ? (rep.fullName.isEmpty

                              ? (role == SessionRole.councilMember ? 'عضو شورا' : 'نماینده')

                              : rep.fullName)

                          : rep.greetingName,

                      subtitle: switch (role) {

                        SessionRole.officeChief =>

                          'مسئول دفتر ${(rep.supervisorFullName ?? '').trim().isEmpty ? 'نماینده' : rep.supervisorFullName!.trim()}',

                        SessionRole.councilMember =>

                          'عضو شورای اسلامی شهر $district',

                        SessionRole.representative =>

                          'نماینده مردم $district',

                      },

                      roleLabel: role.label,

                      initials: rep.initials,

                      avatarUrl: rep.avatarUrl,

                      unreadNotifications: store.unreadNotificationCount,

                      onProfileTap: () => AppShellNav.goToProfile(context),

                      onBellTap: () =>

                          _push(context, const NotificationsPage()),

                    ),

                  ),

                ),

                SliverToBoxAdapter(

                  child: Padding(

                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),

                    child: _StatsStrip(

                      requests: store.newRequestCount,

                      suggestions: store.newSuggestionCount,

                      messages: store.unreadMessageCount,

                      pending: store.pendingResponseCount,

                      onTap: (key) {

                        switch (key) {

                          case _StatKey.requests:

                            _push(context, const PeoplePage());

                          case _StatKey.suggestions:

                            _push(

                              context,

                              PeoplePage(initialFilter: PeopleKind.suggestion),

                            );

                          case _StatKey.messages:

                            _push(

                              context,

                              PeoplePage(

                                initialFilter: PeopleKind.conversation,

                              ),

                            );

                          case _StatKey.pending:

                            _push(context, const PeoplePage());

                        }

                      },

                    ),

                  ),

                ),

                SliverToBoxAdapter(

                  child: _QuickAccessSection(

                    items: quickItems,

                    districtLabel: district,

                    onTap: (key) => _open(context, key),

                  ),

                ),

                const SliverToBoxAdapter(child: SizedBox(height: 28)),

              ],

            );

          },

        ),

      ),

    );

  }

}



enum _StatKey { requests, suggestions, messages, pending }



class _HomeHeader extends StatelessWidget {

  const _HomeHeader({

    required this.repName,

    required this.subtitle,

    required this.roleLabel,

    required this.initials,

    required this.avatarUrl,

    required this.unreadNotifications,

    required this.onProfileTap,

    required this.onBellTap,

  });



  final String repName;

  final String subtitle;

  final String roleLabel;

  final String initials;

  final String? avatarUrl;

  final int unreadNotifications;

  final VoidCallback onProfileTap;

  final VoidCallback onBellTap;



  @override

  Widget build(BuildContext context) {

    final textTheme = Theme.of(context).textTheme;



    return Row(

      children: [

        Expanded(

          child: Material(

            color: Colors.transparent,

            child: InkWell(

              onTap: onProfileTap,

              borderRadius: BorderRadius.circular(16),

              child: Padding(

                padding: const EdgeInsetsDirectional.only(

                  end: 8,

                  top: 4,

                  bottom: 4,

                ),

                child: Row(

                  children: [

                    ParlAvatar(

                      initials: initials,

                      imageUrl: avatarUrl,

                      size: 52,

                      tintIndex: 0,

                      ring: true,

                    ),

                    const SizedBox(width: 12),

                    Expanded(

                      child: Column(

                        crossAxisAlignment: CrossAxisAlignment.start,

                        children: [

                          Text(

                            repName,

                            maxLines: 1,

                            overflow: TextOverflow.ellipsis,

                            style: textTheme.titleLarge?.copyWith(

                              fontSize: 16.5,

                              fontWeight: FontWeight.w800,

                            ),

                          ),

                          const SizedBox(height: 2),

                          Text(

                            subtitle,

                            maxLines: 1,

                            overflow: TextOverflow.ellipsis,

                            style: textTheme.bodySmall?.copyWith(

                              color: AppColors.textSecondary,

                              fontSize: 12,

                            ),

                          ),

                          const SizedBox(height: 4),

                          Container(

                            padding: const EdgeInsets.symmetric(

                              horizontal: 8,

                              vertical: 2,

                            ),

                            decoration: BoxDecoration(

                              color: AppColors.primary.withValues(alpha: 0.1),

                              borderRadius: BorderRadius.circular(999),

                            ),

                            child: Text(

                              roleLabel,

                              style: textTheme.labelSmall?.copyWith(

                                color: AppColors.primaryDark,

                                fontWeight: FontWeight.w800,

                                fontSize: 10,

                              ),

                            ),

                          ),

                        ],

                      ),

                    ),

                  ],

                ),

              ),

            ),

          ),

        ),

        SizedBox(

          width: 42,

          height: 42,

          child: Stack(

            clipBehavior: Clip.none,

            alignment: Alignment.center,

            children: [

              Material(

                color: AppColors.surface,

                shape: const CircleBorder(

                  side: BorderSide(color: AppColors.border),

                ),

                clipBehavior: Clip.none,

                child: InkWell(

                  onTap: onBellTap,

                  customBorder: const CircleBorder(),

                  child: SizedBox(

                    width: 42,

                    height: 42,

                    child: Center(

                      child: FeatureImage(

                        asset: ParlinkGlyphs.notification,

                        size: 22,

                        opacity: unreadNotifications > 0 ? 1 : 0.7,

                      ),

                    ),

                  ),

                ),

              ),

              if (unreadNotifications > 0)

                Positioned(

                  top: -4,

                  left: -4,

                  child: IgnorePointer(

                    child: Container(

                      constraints: const BoxConstraints(minWidth: 20, minHeight: 20),

                      padding: EdgeInsets.symmetric(

                        horizontal: unreadNotifications > 9 ? 5.5 : 0,

                        vertical: 1,

                      ),

                      decoration: BoxDecoration(

                        gradient: const LinearGradient(

                          colors: [Color(0xFFEF4444), Color(0xFFDC2626)],

                          begin: Alignment.topLeft,

                          end: Alignment.bottomRight,

                        ),

                        borderRadius: BorderRadius.circular(999),

                        border: Border.all(color: Colors.white, width: 2),

                        boxShadow: const [

                          BoxShadow(

                            color: Color(0x55DC2626),

                            blurRadius: 6,

                            offset: Offset(0, 2),

                          ),

                        ],

                      ),

                      alignment: Alignment.center,

                      child: Text(

                        unreadNotifications > 99

                            ? '۹۹+'

                            : toPersianNumber(unreadNotifications),

                        textAlign: TextAlign.center,

                        style: const TextStyle(

                          color: Colors.white,

                          fontSize: 10.5,

                          fontWeight: FontWeight.w900,

                          fontFamily: 'Vazirmatn',

                          height: 1.0,

                        ),

                      ),

                    ),

                  ),

                ),

            ],

          ),

        ),

      ],

    );

  }

}



/// نوار آمار فشرده — ۴ کارت هم‌ارتفاع در یک ردیف اسکرول‌پذیر افقی نیست؛

/// دو ردیف ۲×۲ مثل قبل ولی جمع‌وجورتر برای فضای گرید امکانات.

class _StatsStrip extends StatelessWidget {

  const _StatsStrip({

    required this.requests,

    required this.suggestions,

    required this.messages,

    required this.pending,

    required this.onTap,

  });



  final int requests;

  final int suggestions;

  final int messages;

  final int pending;

  final ValueChanged<_StatKey> onTap;



  @override

  Widget build(BuildContext context) {

    return Column(

      children: [

        Row(

          children: [

            Expanded(

              child: _StatCard(

                label: 'درخواست جدید',

                value: requests,

                asset: ParlinkGlyphs.followUp,

                background: AppColors.primary.withValues(alpha: 0.1),

                onTap: () => onTap(_StatKey.requests),

              ),

            ),

            const SizedBox(width: 10),

            Expanded(

              child: _StatCard(

                label: 'پیشنهاد جدید',

                value: suggestions,

                asset: ParlinkGlyphs.suggestions,

                background: AppColors.accent.withValues(alpha: 0.12),

                onTap: () => onTap(_StatKey.suggestions),

              ),

            ),

          ],

        ),

        const SizedBox(height: 10),

        Row(

          children: [

            Expanded(

              child: _StatCard(

                label: 'پیام جدید',

                value: messages,

                asset: ParlinkGlyphs.chat,

                background: AppColors.secondary.withValues(alpha: 0.1),

                onTap: () => onTap(_StatKey.messages),

              ),

            ),

            const SizedBox(width: 10),

            Expanded(

              child: _StatCard(

                label: 'در انتظار',

                value: pending,

                asset: ParlinkGlyphs.meeting,

                background: AppColors.successSoft,

                onTap: () => onTap(_StatKey.pending),

              ),

            ),

          ],

        ),

      ],

    );

  }

}



class _StatCard extends StatelessWidget {

  const _StatCard({

    required this.label,

    required this.value,

    required this.asset,

    required this.background,

    required this.onTap,

  });



  final String label;

  final int value;

  final String asset;

  final Color background;

  final VoidCallback onTap;



  @override

  Widget build(BuildContext context) {

    return Material(

      color: AppColors.surface,

      shape: RoundedRectangleBorder(

        borderRadius: BorderRadius.circular(16),

        side: const BorderSide(color: AppColors.border),

      ),

      clipBehavior: Clip.antiAlias,

      child: InkWell(

        onTap: onTap,

        child: Padding(

          padding: const EdgeInsets.fromLTRB(12, 12, 12, 11),

          child: Row(

            children: [

              Container(

                width: 38,

                height: 38,

                decoration: BoxDecoration(

                  color: background,

                  borderRadius: BorderRadius.circular(12),

                ),

                child: Center(child: FeatureImage(asset: asset, size: 24)),

              ),

              const SizedBox(width: 10),

              Expanded(

                child: Column(

                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [

                    Text(

                      toPersianNumber(value),

                      style: Theme.of(context).textTheme.titleLarge?.copyWith(

                            fontSize: 20,

                            fontWeight: FontWeight.w800,

                            height: 1.1,

                          ),

                    ),

                    const SizedBox(height: 2),

                    Text(

                      label,

                      maxLines: 1,

                      overflow: TextOverflow.ellipsis,

                      style: Theme.of(context).textTheme.bodySmall?.copyWith(

                            color: AppColors.textSecondary,

                            fontSize: 11.5,

                          ),

                    ),

                  ],

                ),

              ),

            ],

          ),

        ),

      ),

    );

  }

}



class _QuickItem {

  const _QuickItem(this.key, this.label);



  final String key;

  final String label;

}



/// گرید امکانات — همان الگوی شهروندان: Wrap سه‌ستونه + کاشی مربعی.

class _QuickAccessSection extends StatelessWidget {

  const _QuickAccessSection({

    required this.items,

    required this.districtLabel,

    required this.onTap,

  });



  final List<_QuickItem> items;

  final String districtLabel;

  final ValueChanged<String> onTap;



  @override

  Widget build(BuildContext context) {

    return Padding(

      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),

      child: Column(

        crossAxisAlignment: CrossAxisAlignment.stretch,

        children: [

          Row(

            children: [

              Expanded(

                child: Text(

                  'امکانات پارلینک',

                  style: Theme.of(context).textTheme.titleSmall?.copyWith(

                        fontWeight: FontWeight.w800,

                        color: AppColors.textPrimary,

                      ),

                ),

              ),

              Container(

                padding:

                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),

                decoration: BoxDecoration(

                  color: AppColors.backgroundAccent,

                  borderRadius: BorderRadius.circular(999),

                ),

                child: Row(

                  mainAxisSize: MainAxisSize.min,

                  children: [

                    const FeatureImage(

                      asset: ParlinkGlyphs.location,

                      size: 16,

                    ),

                    const SizedBox(width: 4),

                    ConstrainedBox(

                      constraints: const BoxConstraints(maxWidth: 120),

                      child: Text(

                        districtLabel,

                        maxLines: 1,

                        overflow: TextOverflow.ellipsis,

                        style: const TextStyle(

                          fontSize: 11.5,

                          fontWeight: FontWeight.w700,

                          color: AppColors.primaryDark,

                        ),

                      ),

                    ),

                  ],

                ),

              ),

            ],

          ),

          const SizedBox(height: 12),

          LayoutBuilder(

            builder: (context, constraints) {

              const columns = 3;

              const spacing = 10.0;

              final cardWidth =

                  (constraints.maxWidth - spacing * (columns - 1)) / columns;



              return Wrap(

                spacing: spacing,

                runSpacing: spacing,

                children: [

                  for (final item in items)

                    SizedBox(

                      width: cardWidth,

                      child: _QuickAccessTile(

                        item: item,

                        onTap: () => onTap(item.key),

                      ),

                    ),

                ],

              );

            },

          ),

        ],

      ),

    );

  }

}



class _QuickAccessTile extends StatelessWidget {

  const _QuickAccessTile({required this.item, required this.onTap});



  final _QuickItem item;

  final VoidCallback onTap;



  @override

  Widget build(BuildContext context) {

    return Material(

      color: AppColors.surface,

      elevation: 0,

      clipBehavior: Clip.antiAlias,

      shape: RoundedRectangleBorder(

        borderRadius: BorderRadius.circular(16),

        side: const BorderSide(color: AppColors.border),

      ),

      child: InkWell(

        onTap: onTap,

        child: AspectRatio(

          aspectRatio: 1,

          child: Padding(

            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),

            child: Column(

              mainAxisAlignment: MainAxisAlignment.center,

              children: [

                FeatureImage(

                  asset: ParlinkGlyphs.forQuickKey(item.key),

                  size: 52,

                ),

                const SizedBox(height: 6),

                Text(

                  item.label,

                  textAlign: TextAlign.center,

                  maxLines: 2,

                  overflow: TextOverflow.ellipsis,

                  style: Theme.of(context).textTheme.labelLarge?.copyWith(

                        fontSize: 12,

                        fontWeight: FontWeight.w700,

                        color: AppColors.primaryDark,

                        height: 1.3,

                      ),

                ),

              ],

            ),

          ),

        ),

      ),

    );

  }

}

