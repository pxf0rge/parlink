import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:parlink/core/network/api_exception.dart';
import 'package:parlink/core/permissions/media_permissions.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/widgets/glass_widgets.dart';
import 'package:parlink/features/contact_requests/data/contact_request_repository.dart';
import 'package:parlink/features/contact_requests/data/contact_request_store.dart';
import 'package:parlink/features/contact_requests/domain/contact_request.dart';
import 'package:parlink/features/contact_requests/presentation/pages/contact_request_result_page.dart';
import 'package:parlink/features/contact_requests/presentation/widgets/contact_chips.dart';

/// فرم «درخواست ارتباط با نماینده».
class RequestContactFormPage extends StatefulWidget {
  const RequestContactFormPage({
    required this.representativeName,
    required this.representativeId,
    this.district = '',
    this.city = '',
    this.isCouncil = false,
    super.key,
  });

  final String representativeName;
  final int representativeId;
  final String district;
  final String city;
  final bool isCouncil;

  @override
  State<RequestContactFormPage> createState() => _RequestContactFormPageState();
}

class _RequestContactFormPageState extends State<RequestContactFormPage> {
  final _description = TextEditingController();
  late final TextEditingController _city;
  final _picker = ImagePicker();
  final _uploadRepo = ContactRequestRepository();

  ContactRequestSubject _subject = ContactRequestSubject.issue;
  ContactPriority _priority = ContactPriority.normal;
  final List<ContactAttachment> _attachments = [];
  bool _submitting = false;
  bool _uploading = false;

  @override
  void initState() {
    super.initState();
    _city = TextEditingController(text: widget.city);
  }

  @override
  void dispose() {
    _description.dispose();
    _city.dispose();
    super.dispose();
  }

  Future<void> _addAttachment() async {
    if (_attachments.length >= 5) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('حداکثر ۵ پیوست مجاز است.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    final source = await showModalBottomSheet<_PickSource>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => _AttachmentSheet(
        onPick: (s) => Navigator.of(context).pop(s),
      ),
    );
    if (source == null || !mounted) return;

    final imageSource =
        source == _PickSource.camera ? ImageSource.camera : ImageSource.gallery;
    final perm = await MediaPermissions.ensureFor(imageSource);
    if (perm != MediaPermissionResult.granted) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('برای پیوست، اجازه دسترسی لازم است.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    XFile? picked;
    try {
      picked = await _picker.pickImage(
        source: imageSource,
        imageQuality: 85,
        maxWidth: 2000,
      );
    } on Object {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('انتخاب فایل ناموفق بود.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    if (picked == null || !mounted) return;

    setState(() => _uploading = true);
    try {
      final bytes = await picked.readAsBytes();
      final name = picked.name.isNotEmpty
          ? picked.name
          : 'image_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final uploaded = await _uploadRepo.uploadAttachment(
        bytes: bytes,
        filename: name,
      );
      if (!mounted) return;
      setState(() {
        _attachments.add(uploaded);
        _uploading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _uploading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), behavior: SnackBarBehavior.floating),
      );
    } on Object {
      if (!mounted) return;
      setState(() => _uploading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('آپلود پیوست ناموفق بود.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _submit() async {
    final description = _description.text.trim();
    if (description.isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('لطفاً توضیح کوتاهی درباره درخواست خود بنویسید.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      return;
    }
    if (widget.representativeId <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(widget.isCouncil
              ? 'این عضو شورا هنوز در سامانه فعال نیست.'
              : 'این نماینده هنوز در پارلینک فعال نیست.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final request = await ContactRequestStore.instance.submitRequest(
        representativeId: widget.representativeId,
        representativeName: widget.representativeName,
        district: widget.district,
        subject: _subject,
        description: description,
        priority: _priority,
        city: _city.text.trim().isEmpty ? widget.city : _city.text.trim(),
        attachments: List.of(_attachments),
      );
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => ContactRequestResultPage(requestId: request.id),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } on Object {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('ثبت درخواست ناموفق بود. دوباره تلاش کنید.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: parlinkAppBar(
        context,
        title: widget.isCouncil
            ? 'ارتباط با عضو شورای شهر'
            : 'درخواست ارتباط با نماینده',
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          _RepresentativeCard(
            name: widget.representativeName,
            district: widget.district,
            isCouncil: widget.isCouncil,
          ),
          const SizedBox(height: 18),
          Text(
            'موضوع',
            style: textTheme.titleSmall?.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          _SubjectPicker(
            selected: _subject,
            onSelect: (value) => setState(() => _subject = value),
          ),
          const SizedBox(height: 18),
          Text(
            'توضیحات',
            style: textTheme.titleSmall?.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _description,
            minLines: 4,
            maxLines: 8,
            textAlign: TextAlign.right,
            decoration: InputDecoration(
              hintText: 'توضیح دهید چه موضوعی را می‌خواهید پیگیری کنید…',
              hintStyle: textTheme.bodyMedium?.copyWith(
                color: AppColors.textMuted,
              ),
              filled: true,
              fillColor: AppColors.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(
                  color: AppColors.primary,
                  width: 1.4,
                ),
              ),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'میزان فوریت',
            style: textTheme.titleSmall?.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          _PriorityPicker(
            selected: _priority,
            onSelect: (value) => setState(() => _priority = value),
          ),
          const SizedBox(height: 18),
          Text(
            'شهر / حوزه',
            style: textTheme.titleSmall?.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _city,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              prefixIcon: const Icon(
                Icons.location_on_outlined,
                color: AppColors.primary,
                size: 20,
              ),
              filled: true,
              fillColor: AppColors.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'پیوست (اختیاری)',
            style: textTheme.titleSmall?.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          if (_attachments.isNotEmpty) ...[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final file in _attachments)
                  Chip(
                    label: Text(file.name, overflow: TextOverflow.ellipsis),
                    deleteIcon: const Icon(Icons.close_rounded, size: 16),
                    onDeleted: _uploading
                        ? null
                        : () => setState(() => _attachments.remove(file)),
                    backgroundColor: AppColors.backgroundAccent,
                    side: BorderSide.none,
                    avatar: Icon(
                      (file.mime ?? '').startsWith('image/')
                          ? Icons.image_outlined
                          : Icons.attach_file_rounded,
                      size: 16,
                      color: AppColors.primaryDark,
                    ),
                    labelStyle: textTheme.labelMedium?.copyWith(
                      color: AppColors.primaryDark,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
          ],
          OutlinedButton.icon(
            onPressed: (_submitting || _uploading) ? null : _addAttachment,
            icon: _uploading
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.attach_file_rounded, size: 19),
            label: Text(_uploading ? 'در حال آپلود…' : 'افزودن پیوست'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primaryDark,
              side: const BorderSide(color: AppColors.primary),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
          const SizedBox(height: 26),
          SizedBox(
            height: 50,
            child: FilledButton(
              onPressed: _submitting ? null : _submit,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: _submitting
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      'ثبت درخواست ارتباط',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                    ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            widget.isCouncil
                ? 'درخواست شما برای بررسی به دفتر عضو شورا ارسال می‌شود و می‌توانید وضعیت آن را پیگیری کنید.'
                : 'درخواست شما برای بررسی به دفتر نماینده ارسال می‌شود و می‌توانید وضعیت آن را پیگیری کنید.',
            textAlign: TextAlign.center,
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.textMuted,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }
}

class _RepresentativeCard extends StatelessWidget {
  const _RepresentativeCard({
    required this.name,
    required this.district,
    this.isCouncil = false,
  });

  final String name;
  final String district;
  final bool isCouncil;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            AppColors.primary.withValues(alpha: 0.12),
            Colors.white,
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: AppColors.primary.withValues(alpha: 0.15),
            child: const Icon(
              Icons.person_rounded,
              color: AppColors.primaryDark,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  district.isEmpty
                      ? (isCouncil
                          ? 'عضو شورای اسلامی شهر'
                          : 'نماینده مجلس شورای اسلامی')
                      : district,
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              'ارتباط با مردم',
              style: textTheme.labelSmall?.copyWith(
                color: AppColors.primaryDark,
                fontWeight: FontWeight.w700,
                fontSize: 10.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SubjectPicker extends StatelessWidget {
  const _SubjectPicker({
    required this.selected,
    required this.onSelect,
  });

  final ContactRequestSubject selected;
  final ValueChanged<ContactRequestSubject> onSelect;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final subject in ContactRequestSubject.values
            .where((s) => s != ContactRequestSubject.meeting))
          _SelectablePill(
            label: subject.label,
            selected: subject == selected,
            onTap: () => onSelect(subject),
          ),
      ],
    );
  }
}

class _PriorityPicker extends StatelessWidget {
  const _PriorityPicker({
    required this.selected,
    required this.onSelect,
  });

  final ContactPriority selected;
  final ValueChanged<ContactPriority> onSelect;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final priority in ContactPriority.values) ...[
          Expanded(
            child: _PriorityOption(
              priority: priority,
              selected: priority == selected,
              onTap: () => onSelect(priority),
            ),
          ),
          if (priority != ContactPriority.values.last) const SizedBox(width: 8),
        ],
      ],
    );
  }
}

class _PriorityOption extends StatelessWidget {
  const _PriorityOption({
    required this.priority,
    required this.selected,
    required this.onTap,
  });

  final ContactPriority priority;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final style = contactPriorityStyle(priority);
    return Material(
      color: selected ? style.background : AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: selected ? style.foreground : AppColors.border,
          width: selected ? 1.3 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 11),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (priority == ContactPriority.urgent)
                Icon(
                  Icons.priority_high_rounded,
                  size: 15,
                  color: style.foreground,
                ),
              if (priority == ContactPriority.important)
                Icon(
                  Icons.flag_rounded,
                  size: 13,
                  color: style.foreground,
                ),
              if (priority == ContactPriority.important ||
                  priority == ContactPriority.urgent)
                const SizedBox(width: 4),
              Text(
                priority.label,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: style.foreground,
                      fontWeight: FontWeight.w800,
                      fontSize: 12.5,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SelectablePill extends StatelessWidget {
  const _SelectablePill({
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
      color: selected ? AppColors.primary : AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(999),
        side: BorderSide(
          color: selected ? AppColors.primary : AppColors.border,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: selected ? Colors.white : AppColors.textSecondary,
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5,
                ),
          ),
        ),
      ),
    );
  }
}

enum _PickSource { gallery, camera }

class _AttachmentSheet extends StatelessWidget {
  const _AttachmentSheet({required this.onPick});

  final ValueChanged<_PickSource> onPick;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.divider,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'افزودن پیوست',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 6),
            Text(
              'تصویر یا مدرک را انتخاب کنید؛ فایل روی سرور بارگذاری می‌شود.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
            ),
            const SizedBox(height: 10),
            ListTile(
              leading: const Icon(Icons.image_outlined, color: AppColors.primary),
              title: const Text('تصویر از گالری'),
              trailing: const Icon(Icons.chevron_left_rounded),
              onTap: () => onPick(_PickSource.gallery),
            ),
            ListTile(
              leading:
                  const Icon(Icons.photo_camera_outlined, color: AppColors.primary),
              title: const Text('عکس با دوربین'),
              trailing: const Icon(Icons.chevron_left_rounded),
              onTap: () => onPick(_PickSource.camera),
            ),
          ],
        ),
      ),
    );
  }
}
