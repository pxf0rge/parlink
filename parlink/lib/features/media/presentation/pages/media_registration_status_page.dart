import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:parlink/core/config/api_config.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/widgets/glass_widgets.dart';
import 'package:parlink/features/media/data/media_store.dart';
import 'package:parlink/features/media/domain/media_models.dart';
import 'package:parlink/features/media/presentation/pages/media_compose_post_page.dart';
import 'package:parlink/features/media/presentation/pages/media_profile_page.dart';
import 'package:parlink/features/media/presentation/pages/media_registration_page.dart';
import 'package:parlink/features/media/presentation/widgets/media_widgets.dart';

/// «وضعیت حساب رسانه» — پیگیری وضعیت تأیید، مشاهده علت رد یا نیاز به اصلاح، و ویرایش مدارک.
class MediaRegistrationStatusPage extends StatefulWidget {
  const MediaRegistrationStatusPage({
    required this.registration,
    super.key,
  });

  final MediaRegistration registration;

  @override
  State<MediaRegistrationStatusPage> createState() =>
      _MediaRegistrationStatusPageState();
}

class _MediaRegistrationStatusPageState
    extends State<MediaRegistrationStatusPage> {
  bool _refreshing = false;

  Future<void> _refreshStatus() async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    try {
      await MediaStore.instance.refreshMyRegistration();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('وضعیت حساب رسانه به‌روزرسانی شد.'),
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 2),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('خطا در دریافت وضعیت از سرور.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  void _openEditRegistration(MediaRegistration reg) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MediaRegistrationPage(initialRegistration: reg),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: MediaStore.instance,
      builder: (context, _) {
        final current = MediaStore.instance.myRegistration;
        final registration = current ?? widget.registration;
        final org = registration.organization;
        final textTheme = Theme.of(context).textTheme;

        final isRejected =
            registration.status == MediaVerificationStatus.rejected;
        final isNeedsChanges =
            registration.status == MediaVerificationStatus.needsChanges;
        final isVerified =
            registration.status == MediaVerificationStatus.verified;

        // Dynamic theme styling per status
        final (Color borderColor, Color gradStart, Color accentColor) = switch (
            registration.status) {
          MediaVerificationStatus.rejected => (
              const Color(0xFFFCA5A5),
              const Color(0xFFFFF1F2),
              const Color(0xFFDC2626),
            ),
          MediaVerificationStatus.needsChanges => (
              const Color(0xFFFCD34D),
              const Color(0xFFFFFBEB),
              const Color(0xFFD97706),
            ),
          MediaVerificationStatus.verified => (
              const Color(0xFF0F766E).withValues(alpha: 0.35),
              const Color(0xFF0F766E).withValues(alpha: 0.12),
              const Color(0xFF0F766E),
            ),
          _ => (
              const Color(0xFFCBD5E1),
              const Color(0xFFF8FAFC),
              AppColors.primary,
            ),
        };

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: parlinkAppBar(
            context,
            title: 'وضعیت حساب رسانه',
            actions: [
              IconButton(
                onPressed: _refreshing ? null : _refreshStatus,
                tooltip: 'تازه‌سازی وضعیت',
                icon: _refreshing
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: [
              // ---------------- Main Organization & Status Card ----------------
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  gradient: LinearGradient(
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                    colors: [gradStart, Colors.white],
                  ),
                  border: Border.all(color: borderColor, width: 1.3),
                  boxShadow: [
                    BoxShadow(
                      color: accentColor.withValues(alpha: 0.06),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    MediaLogoAvatar(
                      initials: org.initials,
                      colorIndex: org.logoColorIndex,
                      logoUrl: org.logoUrl,
                      size: 74,
                    ),
                    const SizedBox(height: 12),
                    MediaVerifiedName(
                      name: org.name,
                      verified: isVerified,
                      tickSize: 18,
                      textAlign: TextAlign.center,
                      style: textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        fontSize: 20,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${org.type.label} · ${org.locationLabel}',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),
                    MediaStatusChip(status: registration.status),

                    // Dedicated Status Explanation Callouts
                    if (isRejected) ...[
                      const SizedBox(height: 16),
                      _RejectionCallout(
                        note: registration.statusNote,
                        onEdit: () => _openEditRegistration(registration),
                      ),
                    ] else if (isNeedsChanges) ...[
                      const SizedBox(height: 16),
                      _NeedsChangesCallout(
                        note: registration.statusNote,
                        onEdit: () => _openEditRegistration(registration),
                      ),
                    ] else if (isVerified) ...[
                      const SizedBox(height: 14),
                      _VerifiedSuccessCallout(note: registration.statusNote),
                    ] else ...[
                      const SizedBox(height: 14),
                      _PendingCallout(note: registration.statusNote),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // ---------------- Quick Action Buttons ----------------
              if (isVerified) ...[
                SizedBox(
                  height: 48,
                  child: FilledButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => MediaProfilePage(mediaId: org.id),
                        ),
                      );
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF0F766E),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.visibility_outlined, size: 18),
                    label: const Text(
                      'مشاهده پروفایل عمومی رسانه',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 48,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const MediaComposePostPage(),
                        ),
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF0F766E),
                      side: const BorderSide(
                          color: Color(0xFF0F766E), width: 1.5),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.edit_note_rounded, size: 20),
                    label: const Text(
                      'انتشار گزارش جدید',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ] else if (isRejected || isNeedsChanges) ...[
                SizedBox(
                  height: 50,
                  child: FilledButton.icon(
                    onPressed: () => _openEditRegistration(registration),
                    style: FilledButton.styleFrom(
                      backgroundColor: isRejected
                          ? const Color(0xFFDC2626)
                          : const Color(0xFFD97706),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 1,
                    ),
                    icon: const Icon(Icons.edit_rounded, size: 19),
                    label: Text(
                      isRejected
                          ? 'ویرایش اطلاعات و ارسال مجدد مدارک'
                          : 'ویرایش و اصلاح نواقص مدارک',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14.5,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: _refreshing ? null : _refreshStatus,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('بررسی مجدد وضعیت از سرور'),
                ),
              ] else ...[
                SizedBox(
                  height: 48,
                  child: FilledButton.icon(
                    onPressed: _refreshing ? null : _refreshStatus,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text(
                      'استعلام وضعیت بررسی',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 16),

              // ---------------- Full Submitted Info Card ----------------
              _InfoCard(
                title: 'اطلاعات ثبت‌شده رسانه',
                children: [
                  _MetaRow(label: 'نوع رسانه', value: org.type.label),
                  _MetaRow(label: 'استان', value: org.province),
                  _MetaRow(label: 'شهر', value: org.city),
                  _MetaRow(label: 'نام مسئول رسانه', value: org.managerName),
                  _MetaRow(
                      label: 'شماره پروانه فعالیت', value: org.licenseNumber),
                  _MetaRow(label: 'مرجع صادرکننده', value: org.licenseIssuer),
                  _MetaRow(
                    label: 'تاریخ اعتبار پروانه',
                    value: org.licenseExpiryLabel.isNotEmpty
                        ? org.licenseExpiryLabel
                        : '—',
                  ),
                  _MetaRow(
                    label: 'نام فایل مدرک پیوست',
                    value: registration.licenseDocumentLabel,
                  ),
                  _MetaRow(
                    label: 'وضعیت در سامانه',
                    value: registration.status.label,
                  ),
                  if (registration.statusNote.isNotEmpty)
                    _MetaRow(
                      label: isRejected
                          ? 'علت رد درخواست'
                          : (isNeedsChanges
                              ? 'موارد نیازمند اصلاح'
                              : 'توضیحات بررسی'),
                      value: registration.statusNote,
                      highlightColor: isRejected
                          ? const Color(0xFFDC2626)
                          : (isNeedsChanges ? const Color(0xFFD97706) : null),
                    ),
                  _MetaRow(
                    label: 'تاریخ ثبت درخواست',
                    value: registration.submittedDateLabel,
                  ),
                  if ((org.licensePath ?? registration.licenseDocumentUrl) !=
                      null) ...[
                    const SizedBox(height: 14),
                    Text(
                      'تصویر پروانه فعالیت پیوست‌شده:',
                      style: textTheme.labelMedium?.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _LicenseThumbnail(
                      urlOrPath:
                          (org.licensePath ?? registration.licenseDocumentUrl)!,
                    ),
                  ],
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

/// باکس اعلان اختصاصی علت رد درخواست
class _RejectionCallout extends StatelessWidget {
  const _RejectionCallout({required this.note, required this.onEdit});

  final String note;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final displayNote = note.trim().isNotEmpty
        ? note.trim()
        : 'درخواست توسط مدیر رد شده است اما جزئیات متنی ثبت نشده است.';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF87171), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(5),
                decoration: const BoxDecoration(
                  color: Color(0xFFFEE2E2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.cancel_rounded,
                  color: Color(0xFFDC2626),
                  size: 20,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'علت رد درخواست ثبت‌نام رسانه:',
                  style: textTheme.titleSmall?.copyWith(
                    color: const Color(0xFFB91C1C),
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFFECACA)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 4,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: SelectableText(
              displayNote,
              style: textTheme.bodyMedium?.copyWith(
                color: const Color(0xFF7F1D1D),
                fontWeight: FontWeight.w600,
                height: 1.7,
                fontSize: 13.5,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(
                Icons.help_outline_rounded,
                size: 15,
                color: Color(0xFF991B1B),
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  'می‌توانید با توجه به علت فوق، اطلاعات خود را اصلاح و مجدداً ارسال کنید.',
                  style: textTheme.bodySmall?.copyWith(
                    color: const Color(0xFF991B1B),
                    fontSize: 11.5,
                    height: 1.45,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// باکس اعلان نیازمند اصلاح
class _NeedsChangesCallout extends StatelessWidget {
  const _NeedsChangesCallout({required this.note, required this.onEdit});

  final String note;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final displayNote = note.trim().isNotEmpty
        ? note.trim()
        : 'مدارک یا مشخصات ارسالی نیازمند بازبینی و اصلاح است.';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFBBF24), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(5),
                decoration: const BoxDecoration(
                  color: Color(0xFFFEF3C7),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.edit_note_rounded,
                  color: Color(0xFFD97706),
                  size: 20,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'موارد نیازمند اصلاح و تکمیل:',
                  style: textTheme.titleSmall?.copyWith(
                    color: const Color(0xFFB45309),
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFFDE68A)),
            ),
            child: SelectableText(
              displayNote,
              style: textTheme.bodyMedium?.copyWith(
                color: const Color(0xFF78350F),
                fontWeight: FontWeight.w600,
                height: 1.7,
                fontSize: 13.5,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'لطفاً موارد ذکرشده را برطرف کرده و دکمه ویرایش را لمس نمایید.',
            style: textTheme.bodySmall?.copyWith(
              color: const Color(0xFF92400E),
              fontSize: 11.5,
            ),
          ),
        ],
      ),
    );
  }
}

/// باکس پیام در حال بررسی
class _PendingCallout extends StatelessWidget {
  const _PendingCallout({required this.note});

  final String note;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final displayNote = note.trim().isNotEmpty
        ? note.trim()
        : 'اطلاعات و مدارک رسانه توسط تیم نظارت پارلینک در حال بررسی است و نتیجه به‌زودی از طریق اعلان‌ها اعلام می‌شود.';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.accent.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.hourglass_top_rounded,
                color: Color(0xFF9A6A00),
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                'درخواست در انتظار بررسی',
                style: textTheme.labelLarge?.copyWith(
                  color: const Color(0xFF9A6A00),
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            displayNote,
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
              height: 1.65,
            ),
          ),
        ],
      ),
    );
  }
}

/// باکس پیام حساب تأییدشده
class _VerifiedSuccessCallout extends StatelessWidget {
  const _VerifiedSuccessCallout({required this.note});

  final String note;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final displayNote = note.trim().isNotEmpty
        ? note.trim()
        : 'حساب رسانه شما با موفقیت تأیید شد و نشان رسمی به شما تعلق گرفت. اکنون می‌توانید در شبکه افراد محتوا منتشر کنید.';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFE7F6F2),
        borderRadius: BorderRadius.circular(14),
        border:
            Border.all(color: const Color(0xFF0F766E).withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.verified_rounded,
            color: Color(0xFF0F766E),
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              displayNote,
              style: textTheme.bodySmall?.copyWith(
                color: const Color(0xFF0F766E),
                fontWeight: FontWeight.w700,
                height: 1.6,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.assignment_outlined,
                size: 18,
                color: AppColors.primary,
              ),
              const SizedBox(width: 8),
              Text(
                title,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
            ],
          ),
          const Divider(height: 24),
          ...children,
        ],
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({
    required this.label,
    required this.value,
    this.highlightColor,
  });

  final String label;
  final String value;
  final Color? highlightColor;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: Text(
              label,
              style: textTheme.labelMedium?.copyWith(
                color: AppColors.textMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 6,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: textTheme.bodyMedium?.copyWith(
                color: highlightColor ?? AppColors.textPrimary,
                fontWeight:
                    highlightColor != null ? FontWeight.w800 : FontWeight.w700,
                fontSize: 13,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LicenseThumbnail extends StatelessWidget {
  const _LicenseThumbnail({required this.urlOrPath});
  final String urlOrPath;

  void _showFullImage(BuildContext context, ImageProvider imageProvider) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: IconButton(
                onPressed: () => Navigator.pop(ctx),
                icon: const Icon(Icons.close_rounded,
                    color: Colors.white, size: 28),
              ),
            ),
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: InteractiveViewer(
                maxScale: 4.0,
                child: Image(
                  image: imageProvider,
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final raw = urlOrPath.trim();
    final isNetwork = raw.startsWith('http://') ||
        raw.startsWith('https://') ||
        raw.startsWith('/');

    final ImageProvider provider;
    final Widget imageWidget;

    if (!isNetwork) {
      final file = File(raw);
      if (!file.existsSync()) {
        return const SizedBox.shrink();
      }
      provider = FileImage(file);
      imageWidget = Image.file(
        file,
        height: 160,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      );
    } else {
      final base = ApiConfig.baseUrl.replaceAll(RegExp(r'/+$'), '');
      final path = raw.startsWith('/') ? raw : '/$raw';
      final fullUrl = raw.startsWith('http') ? raw : '$base$path';
      provider = CachedNetworkImageProvider(fullUrl);
      imageWidget = CachedNetworkImage(
        imageUrl: fullUrl,
        height: 160,
        width: double.infinity,
        fit: BoxFit.cover,
        errorWidget: (_, _, _) => const SizedBox.shrink(),
      );
    }

    return InkWell(
      onTap: () => _showFullImage(context, provider),
      borderRadius: BorderRadius.circular(14),
      child: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: imageWidget,
          ),
          Positioned(
            bottom: 8,
            left: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.zoom_in_rounded, color: Colors.white, size: 16),
                  SizedBox(width: 4),
                  Text(
                    'مشاهده کامل',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
