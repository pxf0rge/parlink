import 'package:flutter/material.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/widgets/glass_widgets.dart';
import 'package:parlink/features/media/data/media_store.dart';
import 'package:parlink/features/media/presentation/widgets/media_widgets.dart';

/// انتشار گزارش جدید از حساب رسانه تأییدشده.
class MediaComposePostPage extends StatefulWidget {
  const MediaComposePostPage({super.key});

  @override
  State<MediaComposePostPage> createState() => _MediaComposePostPageState();
}

class _MediaComposePostPageState extends State<MediaComposePostPage> {
  final _controller = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final body = _controller.text.trim();
    if (body.length < 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('متن گزارش باید حداقل چند جمله باشد.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    setState(() => _submitting = true);
    final post = await MediaStore.instance.createPost(body: body);
    if (!mounted) return;
    setState(() => _submitting = false);
    if (post == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('انتشار ناموفق بود. اتصال و وضعیت تأیید رسانه را بررسی کنید.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    Navigator.of(context).pop(true);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('گزارش منتشر شد.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final org = MediaStore.instance.myRegistration?.organization;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: parlinkAppBar(context, title: 'انتشار گزارش'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          if (org != null)
            MediaVerifiedName(
              name: 'انتشار از طرف «${org.name}»',
              verified: org.verified,
              tickSize: 16,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            maxLines: 8,
            maxLength: 2000,
            decoration: InputDecoration(
              hintText: 'متن گزارش یا خبر را بنویسید…',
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
                borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
              ),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 48,
            child: FilledButton.icon(
              onPressed: _submitting ? null : _submit,
              icon: _submitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.send_rounded, size: 18),
              label: Text(
                _submitting ? 'در حال انتشار…' : 'انتشار',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF0F766E),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
