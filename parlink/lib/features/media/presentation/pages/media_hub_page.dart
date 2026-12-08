import 'package:flutter/material.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/widgets/parlink_icons.dart';
import 'package:parlink/core/widgets/glass_widgets.dart';
import 'package:parlink/features/media/data/media_store.dart';
import 'package:parlink/features/media/domain/media_models.dart';
import 'package:parlink/features/media/presentation/pages/media_compose_post_page.dart';
import 'package:parlink/features/media/presentation/pages/media_interview_page.dart';
import 'package:parlink/features/media/presentation/pages/media_profile_page.dart';
import 'package:parlink/features/media/presentation/pages/media_registration_page.dart';
import 'package:parlink/features/media/presentation/pages/media_registration_status_page.dart';
import 'package:parlink/features/media/presentation/widgets/media_widgets.dart';

/// «رسانه» — رسانه‌های تأییدشده و محتوای آن‌ها در پارلینک.
class MediaHubPage extends StatefulWidget {
  const MediaHubPage({super.key});

  @override
  State<MediaHubPage> createState() => _MediaHubPageState();
}

class _MediaHubPageState extends State<MediaHubPage> {
  @override
  void initState() {
    super.initState();
    MediaStore.instance.ensureSeeded();
    // بارگیری وضعیت ثبت‌نام، فهرست تأییدشده‌ها و مصاحبه‌ها از سرور.
    MediaStore.instance.syncFromServer();
  }

  void _push(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: MediaStore.instance,
      builder: (context, _) {
        final store = MediaStore.instance;
        final mediaList = store.verifiedMedia;
        final posts = store.posts;
        final myRegistration = store.myRegistration;

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: parlinkAppBar(
            context,
            title: 'رسانه',
            actions: [
              IconButton(
                tooltip: 'تازه‌سازی',
                onPressed: () => store.syncFromServer(),
                icon: const Icon(Icons.refresh_rounded),
              ),
              TextButton.icon(
                onPressed: () => _push(context, const MediaInterviewPage()),
                icon: const Icon(ParlinkIcons.mic, size: 18),
                label: const Text('مصاحبه'),
              ),
              TextButton.icon(
                onPressed: myRegistration != null
                    ? () => _push(
                          context,
                          MediaRegistrationStatusPage(
                            registration: myRegistration,
                          ),
                        )
                    : () => _push(context, const MediaRegistrationPage()),
                icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
                label: Text(
                  myRegistration != null ? 'وضعیت من' : 'ثبت‌نام',
                ),
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: RefreshIndicator(
            color: AppColors.primary,
            onRefresh: store.syncFromServer,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
              children: [
              _IntroCard(
                onRegister: myRegistration == null
                    ? () => _push(context, const MediaRegistrationPage())
                    : null,
                myRegistration: myRegistration,
                onOpenStatus: myRegistration == null
                    ? null
                    : () => _push(
                        context,
                        MediaRegistrationStatusPage(
                          registration: myRegistration,
                        ),
                      ),
              ),
              if (myRegistration != null &&
                  myRegistration.status ==
                      MediaVerificationStatus.verified) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: FilledButton.icon(
                    onPressed: () =>
                        _push(context, const MediaComposePostPage()),
                    icon: const Icon(Icons.edit_note_rounded, size: 18),
                    label: const Text('انتشار گزارش جدید'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              Text(
                'رسانه‌های تأییدشده',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                'حساب این رسانه‌ها توسط تیم پارلینک تأیید شده و محتوای آن‌ها '
                'با نشان «رسانه تأییدشده» نمایش داده می‌شود.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textMuted,
                      height: 1.6,
                    ),
              ),
              const SizedBox(height: 10),
              if (mediaList.isEmpty)
                const EmptyCard(text: 'هنوز رسانه‌ای تأیید نشده است.')
              else
                for (final media in mediaList) ...[
                  _MediaListCard(
                    media: media,
                    onTap: () => _push(
                      context,
                      MediaProfilePage(mediaId: media.id),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              const SizedBox(height: 12),
              Text(
                'آخرین محتوای رسانه‌ها در شبکه افراد',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 10),
              if (posts.isEmpty)
                const EmptyCard(text: 'هنوز محتوایی منتشر نشده است.')
              else
                for (final post in posts) ...[
                  MediaPostCard(
                    post: post,
                    onLike: () => store.toggleLikePost(post.id),
                    onMediaTap: () {
                      final media = store.mediaById(post.mediaId);
                      if (media != null) {
                        _push(context, MediaProfilePage(mediaId: media.id));
                      }
                    },
                  ),
                  const SizedBox(height: 10),
                ],
            ],
            ),
          ),
        );
      },
    );
  }
}

class _IntroCard extends StatelessWidget {
  const _IntroCard({
    required this.onRegister,
    required this.myRegistration,
    required this.onOpenStatus,
  });

  final VoidCallback? onRegister;
  final MediaRegistration? myRegistration;
  final VoidCallback? onOpenStatus;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final registration = myRegistration;

    if (registration != null) {
      return SurfaceCard(
        padding: const EdgeInsets.all(14),
        radius: 18,
        onTap: onOpenStatus,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MediaLogoAvatar(
              initials: registration.organization.initials,
              colorIndex: registration.organization.logoColorIndex,
              logoUrl: registration.organization.logoUrl,
              size: 48,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MediaVerifiedName(
                    name: registration.organization.name,
                    verified: registration.status ==
                        MediaVerificationStatus.verified,
                    tickSize: 15,
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'ثبت‌نام: ${registration.submittedDateLabel}',
                    style: textTheme.labelSmall?.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  MediaStatusChip(status: registration.status),
                  if (registration.status == MediaVerificationStatus.rejected) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF2F2),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFFECACA)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.error_outline_rounded,
                                color: Color(0xFFDC2626),
                                size: 14,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                'علت رد درخواست:',
                                style: textTheme.labelSmall?.copyWith(
                                  color: const Color(0xFFB91C1C),
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            registration.statusNote.isNotEmpty
                                ? registration.statusNote
                                : 'توضیحی ثبت نشده است.',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodySmall?.copyWith(
                              color: const Color(0xFF7F1D1D),
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              height: 1.45,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ] else if (registration.status ==
                      MediaVerificationStatus.needsChanges) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFBEB),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFFDE68A)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.edit_note_rounded,
                                color: Color(0xFFD97706),
                                size: 15,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                'نیازمند اصلاح مدارک:',
                                style: textTheme.labelSmall?.copyWith(
                                  color: const Color(0xFFB45309),
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            registration.statusNote.isNotEmpty
                                ? registration.statusNote
                                : 'مدارک نیازمند تکمیل است.',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodySmall?.copyWith(
                              color: const Color(0xFF78350F),
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              height: 1.45,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (onOpenStatus != null)
              IconButton(
                onPressed: onOpenStatus,
                icon: const Icon(
                  Icons.chevron_left_rounded,
                  color: AppColors.textMuted,
                ),
              ),
          ],
        ),
      );
    }

    return SurfaceCard(
      padding: const EdgeInsets.all(16),
      radius: 18,
      child: Row(
        children: [
          AccentIconBox(
            icon: ParlinkIcons.video,
            color: AppColors.moduleRose,
            size: 52,
            iconSize: 26,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'رسانه‌ها در پارلینک',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'رسانه رسمی شماست؟ ثبت‌نام کنید و با نشان تأییدشده در شبکه افراد محتوا منتشر کنید.',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.6,
                  ),
                ),
                if (onRegister != null) ...[
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 38,
                    child: FilledButton.icon(
                      onPressed: onRegister,
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('ثبت‌نام رسانه'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MediaListCard extends StatelessWidget {
  const _MediaListCard({required this.media, required this.onTap});

  final MediaOrganization media;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SurfaceCard(
      padding: const EdgeInsets.all(14),
      radius: 18,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              MediaLogoAvatar(
                initials: media.initials,
                colorIndex: media.logoColorIndex,
                logoUrl: media.logoUrl,
                size: 46,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: MediaVerifiedName(
                            name: media.name,
                            verified: media.verified,
                            tickSize: 16,
                            style: textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        if (media.verified) ...[
                          const SizedBox(width: 6),
                          const VerifiedMediaBadge(compact: true),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${media.type.label} · ${media.locationLabel}',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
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
          if (media.description.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              media.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
                height: 1.6,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            '${media.postsCount} محتوا در شبکه افراد',
            style: textTheme.labelSmall?.copyWith(
              color: AppColors.primaryDark,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class EmptyCard extends StatelessWidget {
  const EmptyCard({required this.text, super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: Text(
          text,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.textMuted,
              ),
        ),
      ),
    );
  }
}
