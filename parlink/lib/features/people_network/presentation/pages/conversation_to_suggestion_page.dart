import 'package:flutter/material.dart';
import 'package:parlink/core/network/api_exception.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/widgets/glass_widgets.dart';
import 'package:parlink/core/widgets/parlink_app_bar.dart';
import 'package:parlink/features/people_network/data/people_dialogue_repository.dart';
import 'package:parlink/features/people_network/presentation/widgets/dialogue_widgets.dart';
import 'package:parlink/features/suggestions/presentation/pages/create_suggestion_page.dart';

class ConversationToSuggestionPage extends StatefulWidget {
  const ConversationToSuggestionPage({
    super.key,
    required this.postId,
    this.initialTitle,
  });

  final int postId;
  final String? initialTitle;

  @override
  State<ConversationToSuggestionPage> createState() =>
      _ConversationToSuggestionPageState();
}

class _ConversationToSuggestionPageState
    extends State<ConversationToSuggestionPage> {
  final _repo = PeopleDialogueRepository();
  late final TextEditingController _titleCtrl;
  final _summaryCtrl = TextEditingController();
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.initialTitle ?? '');
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _summaryCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final summary = _summaryCtrl.text.trim();
    if (summary.length < 20) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('جمع‌بندی را کامل‌تر بنویسید.')),
      );
      return;
    }
    setState(() => _submitting = true);
    try {
      await _repo.convertToSuggestion(
        postId: widget.postId,
        summary: summary,
        title: _titleCtrl.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('پیش‌نویس پیشنهاد از این گفتگو ساخته شد.'),
        ),
      );
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const CreateSuggestionPage()),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e is ApiException ? e.message : 'تبدیل ناموفق بود.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: parlinkAppBar(context, title: 'از گفتگو به پیشنهاد'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          const DialogueHeroBanner(
            asset: DialogueAssets.bannerToSuggestion,
            title: 'جمع‌بندی گفتگو',
            subtitle:
                'نکات کلیدی گفتگو را خلاصه کنید تا به پیشنهاد مردمی تبدیل شود.',
            height: 130,
          ),
          const SizedBox(height: 14),
          SurfaceCard(
            child: Column(
              children: [
                TextField(
                  controller: _titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'عنوان پیشنهاد',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _summaryCtrl,
                  minLines: 6,
                  maxLines: 10,
                  decoration: const InputDecoration(
                    labelText: 'جمع‌بندی و راهکار',
                    alignLabelWithHint: true,
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _submitting ? null : _submit,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.moduleOrange,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            child: _submitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('ساخت پیشنهاد از گفتگو'),
          ),
        ],
      ),
    );
  }
}
