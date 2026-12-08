import 'package:flutter/material.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/widgets/glass_widgets.dart';
import 'package:parlink/features/media/data/media_store.dart';
import 'package:parlink/features/media/presentation/widgets/media_widgets.dart';

/// پروفایل یک رسانه تأییدشده + محتوای اخیر آن.
class MediaProfilePage extends StatelessWidget {
  const MediaProfilePage({required this.mediaId, super.key});

  final String mediaId;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: MediaStore.instance,
      builder: (context, _) {
        final store = MediaStore.instance;
        final media = store.mediaById(mediaId);
        if (media == null) {
          return Scaffold(
            backgroundColor: AppColors.background,
            appBar: parlinkAppBar(context, title: 'رسانه'),
            body: const Center(child: Text('این رسانه در داده نمایشی نیست.')),
          );
        }
        final posts = store.postsByMedia(mediaId);
        final textTheme = Theme.of(context).textTheme;

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: parlinkAppBar(context, title: 'پروفایل رسانه'),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  gradient: LinearGradient(
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                    colors: [
                      const Color(0xFF0F766E).withValues(alpha: 0.12),
                      Colors.white,
                    ],
                  ),
                  border: Border.all(
                    color: const Color(0xFF0F766E).withValues(alpha: 0.25),
                  ),
                ),
                child: Column(
                  children: [
                    MediaLogoAvatar(
                      initials: media.initials,
                      colorIndex: media.logoColorIndex,
                      logoUrl: media.logoUrl,
                      size: 76,
                    ),
                    const SizedBox(height: 14),
                    MediaVerifiedName(
                      name: media.name,
                      verified: media.verified,
                      tickSize: 20,
                      textAlign: TextAlign.center,
                      style: textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (media.verified) const VerifiedMediaBadge(),
                    const SizedBox(height: 8),
                    Text(
                      '${media.type.label} · ${media.locationLabel}',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    if (media.description.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(
                        media.description,
                        textAlign: TextAlign.center,
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                          height: 1.7,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    _MetaRow(icon: Icons.business_outlined, value: media.type.label),
                    _MetaRow(
                      icon: Icons.location_on_outlined,
                      value: media.locationLabel,
                    ),
                    _MetaRow(
                      icon: Icons.verified_user_outlined,
                      value: 'پروانه ${media.licenseNumber} — ${media.licenseIssuer}',
                    ),
                    _MetaRow(
                      icon: Icons.event_outlined,
                      value: 'اعتبار پروانه: ${media.licenseExpiryLabel}',
                    ),
                    _MetaRow(
                      icon: Icons.person_outline_rounded,
                      value: 'مسئول: ${media.managerName}',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'محتوا در شبکه افراد (${posts.length})',
                style: textTheme.titleSmall?.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              if (posts.isEmpty)
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.article_outlined,
                        size: 36,
                        color: AppColors.primary.withValues(alpha: 0.5),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'هنوز محتوایی منتشر نشده است',
                        style: textTheme.bodyMedium?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                )
              else
                for (final post in posts) ...[
                  MediaPostCard(
                    post: post,
                    onLike: () => store.toggleLikePost(post.id),
                  ),
                  const SizedBox(height: 10),
                ],
            ],
          ),
        );
      },
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({required this.icon, required this.value});

  final IconData icon;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Icon(icon, size: 17, color: AppColors.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
