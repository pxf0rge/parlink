import 'package:flutter/material.dart';
import 'package:parlink_web/core/theme.dart';
import 'package:parlink_web/features/suggestions/domain/suggestion_models.dart';

class CompleteExplanationWebPage extends StatefulWidget {
  const CompleteExplanationWebPage({required this.suggestion, super.key});

  final Suggestion suggestion;

  @override
  State<CompleteExplanationWebPage> createState() => _CompleteExplanationWebPageState();
}

class _CompleteExplanationWebPageState extends State<CompleteExplanationWebPage> {
  final _textController = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  Future<void> _submitCompletion() async {
    final text = _textController.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('لطفاً توضیحات تکمیلی یا مدارک را وارد فرمایید.')),
      );
      return;
    }

    setState(() => _busy = true);
    await Future.delayed(const Duration(milliseconds: 500));
    if (mounted) {
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('توضیحات تکمیلی با موفقیت برای کارگروه بررسی ارسال گردید.'),
          backgroundColor: AppColors.primary,
        ),
      );
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('تکمیل و رفع نقص پیشنهاد'),
        centerTitle: true,
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 1,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 700),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'پیشنهاد: ${widget.suggestion.title}',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'چنانچه نیاز به ارائه مستندات الحاقی، پیوست متن قانون یا رفع ابهام دارید، توضیحات تکمیلی خود را در کادر زیر ثبت فرمایید.',
                      style: TextStyle(fontSize: 13, color: Color(0xFF64748B), height: 1.6),
                    ),
                    const SizedBox(height: 20),
                    TextField(
                      controller: _textController,
                      maxLines: 8,
                      decoration: InputDecoration(
                        labelText: 'متن توضیحات تکمیلی *',
                        hintText: 'توضیحات، بندها یا شواهد مورد نظر خود را بنویسید...',
                        alignLabelWithHint: true,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: _busy ? null : _submitCompletion,
                      icon: _busy
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.send_rounded),
                      label: const Text('ثبت و ارسال توضیحات تکمیلی'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(double.infinity, 48),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
