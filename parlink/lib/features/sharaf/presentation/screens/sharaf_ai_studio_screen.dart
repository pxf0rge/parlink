import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_issue_model.dart';
import 'package:parlink/features/sharaf/data/repositories/sharaf_repository_impl.dart';
import 'package:parlink/features/sharaf/domain/entities/sharaf_role.dart';
import 'package:parlink/features/sharaf/domain/repositories/sharaf_repository.dart';
import 'package:parlink/features/sharaf/presentation/bloc/sharaf_auth_cubit.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_form_screen.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_ai_mode_selector.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_back_header.dart';

/// تنظیمات دستیار هوش مصنوعی متناسب با هر نقش رسمی در پارلینک شرف
class _RoleAiConfig {
  final String aiTitle;
  final String aiHelp;
  final List<String> prompts;
  final List<String> steps;
  final List<String> labTips;
  final String defaultFocus;
  final String kind;

  const _RoleAiConfig({
    required this.aiTitle,
    required this.aiHelp,
    required this.prompts,
    required this.steps,
    required this.labTips,
    required this.defaultFocus,
    required this.kind,
  });
}

final Map<String, _RoleAiConfig> _roleAiConfigs = {
  'university_prof': const _RoleAiConfig(
    aiTitle: 'همراه پژوهش و تصمیم',
    aiHelp: 'برای تبدیل پژوهش به متن روشن و مشخص‌کردن آنچه هنوز نمی‌دانیم.',
    prompts: ['خلاصهٔ سیاستی', 'شکاف شواهد', 'پرسش بعدی'],
    steps: [
      'مسئله و دامنهٔ پژوهش را در یک بند بنویسید.',
      'یافته را همراه منبع و محدودیت بیان کنید.',
      'گزینهٔ قابل‌بررسی و دادهٔ لازم برای تصمیم را مشخص کنید.',
    ],
    labTips: [
      'عنوان یادداشت باید به یک تصمیم یا پرسش مشخص وصل باشد.',
      'پیشنهاد سیاستی را از یافتهٔ علمی جدا کنید.',
      'منبع و محدودیت هر استدلال را همراه آن نگه دارید.',
    ],
    defaultFocus: 'حکمرانی آب',
    kind: 'research',
  ),
  'young_innovator': const _RoleAiConfig(
    aiTitle: 'همراه طراحی آزمایش',
    aiHelp: 'برای کوچک‌کردن دامنهٔ اجرا و مشخص‌کردن نیاز و معیار ارزیابی.',
    prompts: ['دامنهٔ آزمایش', 'معیار موفقیت', 'نیازهای اجرا'],
    steps: [
      'آزمایش را به یک محل، مدت و گروه محدود وصل کنید.',
      'امکانات، وابستگی‌ها و مسئول اجرا را روشن کنید.',
      'معیار موفقیت و شرایط توقف را از قبل بنویسید.',
    ],
    labTips: [
      'محصول را با نیاز واقعیِ مسئله تطبیق دهید.',
      'آمادگی محل و مجوزها را جدا از توان فنی بررسی کنید.',
      'حمایت و هزینه هنوز نیازمند بررسی جداگانه است.',
    ],
    defaultFocus: 'فناوری آب',
    kind: 'pilot',
  ),
  'specialist': const _RoleAiConfig(
    aiTitle: 'همراه تجربه و اجرا',
    aiHelp: 'برای استخراج درس تجربه و روشن‌کردن مسئول اقدام بعدی.',
    prompts: ['درس تجربه', 'مقایسهٔ راه‌ها', 'گره هماهنگی'],
    steps: [
      'تجربه و زمینهٔ وقوع آن را جداگانه بنویسید.',
      'گره اجرایی و نقش هر مجموعه را مشخص کنید.',
      'اقدام بعدی را با مسئول و شرط انجام آن پیشنهاد دهید.',
    ],
    labTips: [
      'نام یک مسئول در نقشه، به معنی تعهد واقعی او نیست.',
      'کارهای نیازمند هماهنگی و منابع را جدا کنید.',
      'درس تجربه را با شرایط کاربرد آن ثبت کنید.',
    ],
    defaultFocus: 'مدیریت اجرایی',
    kind: 'lesson',
  ),
  'civic_lead': const _RoleAiConfig(
    aiTitle: 'همراه گزارش میدان',
    aiHelp: 'برای کنارهم‌گذاشتن مشاهده‌ها با حفظ منبع و تفکیک برداشت.',
    prompts: ['جمع‌بندی مشاهدات', 'مشاهده یا برداشت؟', 'شواهد کم داریم؟'],
    steps: [
      'هر مشاهده را با منبع، محدودهٔ کلی و زمان آن نگه دارید.',
      'نکتهٔ مشترک را جدا از اختلاف‌ها بیان کنید.',
      'نیاز به بررسی بعدی را بدون تعمیم به تمام مردم مشخص کنید.',
    ],
    labTips: [
      'منبع هر گزارش در جمع‌بندی باقی بماند.',
      'اطلاعات شناسایی اشخاص در متن عمومی وارد نشود.',
      'جمع‌بندی چند مشاهده، جای پیمایش و آمار عمومی را نمی‌گیرد.',
    ],
    defaultFocus: 'محیط زیست محلی',
    kind: 'field',
  ),
  'student': const _RoleAiConfig(
    aiTitle: 'همراه فعالیت دانشجویی',
    aiHelp: 'برای روشن‌کردن مراحل کار و پرسش دقیق از راهنما؛ نتیجه را خودتان می‌نویسید.',
    prompts: ['قدم بعدی', 'مرور مقایسه', 'پرسش از راهنما'],
    steps: [
      'هدف فعالیت و خروجی کوتاه آن را مشخص کنید.',
      'دو متن را با یک معیار مشترک مقایسه کنید.',
      'یک پرسش دربارهٔ شواهد ناقص برای راهنما بنویسید.',
    ],
    labTips: [
      'فعالیت را متناسب با زمان و مهارت فعلی انتخاب کنید.',
      'منبع و برداشت خودتان را از هم جدا کنید.',
      'یادگیری با بازخورد راهنما تکمیل می‌شود.',
    ],
    defaultFocus: 'اقتصاد و توسعه',
    kind: 'assignment',
  ),
  'press_rep': const _RoleAiConfig(
    aiTitle: 'همراه پرسش و منبع',
    aiHelp: 'برای وصل‌کردن پرسش به منبع و مشخص‌کردن اطلاعات تأییدنشده.',
    prompts: ['ادعا و منبع', 'پرسش دقیق', 'موارد نامعلوم'],
    steps: [
      'ادعا را کنار منبع موجود در بسته بنویسید.',
      'موارد نامعلوم و دادهٔ لازم برای بررسی را مشخص کنید.',
      'پرسش را به همان خلأ اطلاعاتی وصل کنید.',
    ],
    labTips: [
      'عدد یا نقل‌قولی که منبع ندارد تولید نکنید.',
      'پاسخ دبیر نشست و مصاحبه با دفتر، دو مسیر جدا هستند.',
      'خلاصهٔ رسانه‌ای باید موارد نامعلوم را حفظ کند.',
    ],
    defaultFocus: 'مسائل اجتماعی',
    kind: 'question',
  ),
  'mp_rep': const _RoleAiConfig(
    aiTitle: 'همراه نظارت و تقنین',
    aiHelp: 'برای خلاصه‌سازی شواهد کارگروه‌ها، تشخیص خلأ قانونی و تدوین استعلام نظارتی.',
    prompts: ['جمع‌بندی نظارتی', 'خلأ قانونی', 'استعلام از کارگروه'],
    steps: [
      'یافته‌های کارگروه و گزارش‌های دستگاه متولی را کنار هم بگذارید.',
      'بندهای قانونی مرتبط و خلأ آیین‌نامه‌ای را مشخص کنید.',
      'پرسش شفاف‌سازی را دقیق و قابل‌پاسخ برای کارگروه تنظیم کنید.',
    ],
    labTips: [
      'استعلام دقیق به داده قابل‌اندازه‌گیری و زمان‌بندی مشخص اشاره دارد.',
      'پیشنهادهای اصلاحی را به ماده قانونی یا کمیسیون تخصصی وصل کنید.',
      'پیش از طرح در صحن، محدودیت‌های اجرایی دستگاه را بررسی کنید.',
    ],
    defaultFocus: 'قانون‌گذاری و نظارت',
    kind: 'issue',
  ),
};

/// صفحهٔ «دستیار من» در پارلینک شرف متصل به سرویس تحلیل سیاستی و پیش‌نویس‌های ابری
class SharafAiStudioScreen extends StatefulWidget {
  final SharafRepository? repository;
  final String? initialIssueId;
  final String? initialTopic;
  final String? initialText;

  const SharafAiStudioScreen({
    super.key,
    this.repository,
    this.initialIssueId,
    this.initialTopic,
    this.initialText,
  });

  @override
  State<SharafAiStudioScreen> createState() => _SharafAiStudioScreenState();
}

class _SharafAiStudioScreenState extends State<SharafAiStudioScreen> {
  late final SharafRepository _repo;

  final _topicController = TextEditingController();
  final _textController = TextEditingController();

  int _selectedMode = 0;
  String _selectedIssueId = 'water';
  String _selectedIssueTitle = '';
  List<SharafIssueModel> _issues = const [];
  bool _isLoadingIssues = true;
  String? _issuesError;

  bool _hasCustomTopic = false;
  String? _lastAppliedDefaultFocus;
  bool _isBusy = false;
  bool _isDraftSyncedBanner = false;
  Map<String, dynamic>? _result;
  List<Map<String, dynamic>> _savedDrafts = const [];

  @override
  void initState() {
    super.initState();
    _repo = widget.repository ?? SharafRepositoryImpl();

    if (widget.initialIssueId != null && widget.initialIssueId!.trim().isNotEmpty) {
      _selectedIssueId = widget.initialIssueId!.trim();
    }
    if (widget.initialTopic != null && widget.initialTopic!.trim().isNotEmpty) {
      _topicController.text = widget.initialTopic!.trim();
      _hasCustomTopic = true;
    }
    if (widget.initialText != null && widget.initialText!.trim().isNotEmpty) {
      _textController.text = widget.initialText!.trim();
    }

    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    await Future.wait([
      _loadIssues(),
      _loadSavedDrafts(),
    ]);
  }

  Future<void> _loadIssues() async {
    if (mounted) {
      setState(() {
        _isLoadingIssues = true;
        _issuesError = null;
      });
    }
    try {
      final list = await _repo.getStrategicIssues();
      if (!mounted) return;
      setState(() {
        _issues = list;
        _isLoadingIssues = false;
        if (list.isNotEmpty) {
          final match = list.where((i) => i.id == _selectedIssueId).firstOrNull ?? list.first;
          _selectedIssueId = match.id;
          _selectedIssueTitle = match.titleFa;
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoadingIssues = false;
        _issuesError = 'دریافت فهرست مسائل با خطا مواجه شد.';
      });
    }
  }

  Future<void> _loadSavedDrafts() async {
    try {
      final rawDrafts = await _repo.getSavedAiDrafts();
      if (!mounted) return;
      final normalized = rawDrafts
          .map(_normalizeServerDraftRow)
          .where((item) => item['topic'].toString().isNotEmpty)
          .toList();
      setState(() {
        _savedDrafts = normalized;
      });
    } catch (_) {
      // سازگاری با مخازن تست که متد تاریخچه ابری را شبیه‌سازی نکرده‌اند
    }
  }

  Map<String, dynamic> _normalizeServerDraftRow(Map<String, dynamic> row) {
    final rawGen = row['generated_result'];
    final gen = rawGen is Map
        ? Map<String, dynamic>.from(rawGen)
        : <String, dynamic>{};
    final topic = row['topic']?.toString() ?? '';
    final points = (gen['key_points'] as List?)
            ?.map((e) => e.toString().trim())
            .where((s) => s.isNotEmpty)
            .toList() ??
        <String>[];
    return {
      'draft_id': row['id'] is int
          ? row['id'] as int
          : int.tryParse(row['id']?.toString() ?? '0') ?? 0,
      'issue_id': row['issue_id']?.toString() ?? 'water',
      'issue_title': row['issue_title']?.toString() ?? '',
      'mode': row['mode'] is int
          ? row['mode'] as int
          : int.tryParse(row['mode']?.toString() ?? '0') ?? 0,
      'topic': topic,
      'input': row['prompt_text']?.toString() ?? '',
      'structured_title': gen['structured_title']?.toString() ?? topic,
      'summary': gen['summary']?.toString() ?? '',
      'key_points': points,
      'evidence_gap': gen['evidence_gap']?.toString() ?? '',
      'policy_implications': gen['policy_implications']?.toString() ?? '',
      'recommended_kind': gen['recommended_kind']?.toString() ?? '',
      'engine': gen['engine']?.toString() ?? 'parlink_ai_nemotron',
      'created_at': row['created_at']?.toString() ?? '',
    };
  }

  Map<String, dynamic> _normalizeGenerateResponse(
    Map<String, dynamic> res, {
    required String issueId,
    required String issueTitle,
    required int mode,
    required String topic,
    required String inputText,
  }) {
    final rawResult = res['result'];
    final resultMap = rawResult is Map
        ? Map<String, dynamic>.from(rawResult)
        : Map<String, dynamic>.from(res);
    final points = (resultMap['key_points'] as List?)
            ?.map((e) => e.toString().trim())
            .where((s) => s.isNotEmpty)
            .toList() ??
        <String>[];
    final draftId = res['draft_id'] is int
        ? res['draft_id'] as int
        : int.tryParse(res['draft_id']?.toString() ?? '0') ?? 0;

    return {
      'draft_id': draftId,
      'issue_id': res['issue_id']?.toString() ?? issueId,
      'issue_title': res['issue_title']?.toString() ?? issueTitle,
      'mode': res['mode'] is int ? res['mode'] as int : mode,
      'mode_name': res['mode_name']?.toString() ?? '',
      'topic': topic,
      'input': inputText,
      'structured_title':
          resultMap['structured_title']?.toString().trim().isNotEmpty == true
              ? resultMap['structured_title'].toString().trim()
              : topic,
      'summary': resultMap['summary']?.toString() ?? '',
      'key_points': points,
      'evidence_gap': resultMap['evidence_gap']?.toString() ?? '',
      'policy_implications': resultMap['policy_implications']?.toString() ?? '',
      'recommended_kind': resultMap['recommended_kind']?.toString() ?? '',
      'engine': resultMap['engine']?.toString() ?? 'parlink_ai_nemotron',
      'created_at': DateTime.now().toIso8601String(),
    };
  }

  _RoleAiConfig _getConfig(SharafRole role) {
    final canonicalId = SharafRole.findById(role.id).id;
    return _roleAiConfigs[canonicalId] ?? _roleAiConfigs['university_prof']!;
  }

  @override
  void dispose() {
    _topicController.dispose();
    _textController.dispose();
    super.dispose();
  }

  Future<void> _handleGenerate() async {
    final topic = _topicController.text.trim();
    final text = _textController.text.trim();

    if (topic.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'لطفاً موضوع کار خود را بنویسید.',
            style: TextStyle(fontFamily: 'Vazirmatn'),
          ),
        ),
      );
      return;
    }

    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'لطفاً متن، مشاهده یا پرسش خود را وارد کنید.',
            style: TextStyle(fontFamily: 'Vazirmatn'),
          ),
        ),
      );
      return;
    }

    final targetIssueId = _selectedIssueId.isNotEmpty
        ? _selectedIssueId
        : (_issues.firstOrNull?.id ?? 'water');

    setState(() {
      _isBusy = true;
      _result = null;
      _isDraftSyncedBanner = false;
    });

    try {
      final res = await _repo.generateAiPolicyDraft(
        issueId: targetIssueId,
        mode: _selectedMode,
        topic: topic,
        text: text,
      );

      if (!mounted) return;
      final normalized = _normalizeGenerateResponse(
        res,
        issueId: targetIssueId,
        issueTitle: _selectedIssueTitle,
        mode: _selectedMode,
        topic: topic,
        inputText: text,
      );

      setState(() {
        _isBusy = false;
        _result = normalized;
        _isDraftSyncedBanner = true;
        _savedDrafts = [
          normalized,
          ..._savedDrafts.where((d) =>
              d['draft_id'] == 0 || d['draft_id'] != normalized['draft_id']),
        ];
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isBusy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'خطا در دریافت تحلیل هوشمند: $e',
            style: const TextStyle(fontFamily: 'Vazirmatn'),
          ),
          backgroundColor: const Color(0xFFB91C1C),
        ),
      );
    }
  }

  void _restoreDraft(Map<String, dynamic> draft) {
    final issueId = draft['issue_id']?.toString() ?? _selectedIssueId;
    final issueMatch = _issues.where((i) => i.id == issueId).firstOrNull;
    setState(() {
      if (_issues.isEmpty || issueMatch != null) {
        _selectedIssueId = issueId;
        _selectedIssueTitle =
            issueMatch?.titleFa ?? (draft['issue_title']?.toString() ?? issueId);
      }
      _selectedMode = (draft['mode'] as int? ?? 0).clamp(0, 2);
      _hasCustomTopic = true;
      _topicController.text = draft['topic']?.toString() ?? '';
      _textController.text = draft['input']?.toString() ?? '';
      _result = Map<String, dynamic>.from(draft);
      _isDraftSyncedBanner = true;
    });
  }

  Future<void> _confirmSaveDraftForLater() async {
    if (_result == null) return;
    await _loadSavedDrafts();
    if (!mounted) return;
    setState(() => _isDraftSyncedBanner = true);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'تحلیل در فهرست پیش‌نویس‌های ابری حساب شما ذخیره شد.',
          style: TextStyle(fontFamily: 'Vazirmatn'),
        ),
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<void> _deleteDraft(int draftId) async {
    if (draftId <= 0) return;
    try {
      await _repo.deleteSavedAiDraft(draftId);
      if (!mounted) return;
      setState(() {
        _savedDrafts =
            _savedDrafts.where((d) => d['draft_id'] != draftId).toList();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'پیش‌نویس از تاریخچه حذف شد.',
            style: TextStyle(fontFamily: 'Vazirmatn'),
          ),
          duration: Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'حذف پیش‌نویس ناموفق بود: $e',
            style: const TextStyle(fontFamily: 'Vazirmatn'),
          ),
          backgroundColor: const Color(0xFFB91C1C),
        ),
      );
    }
  }

  String _resolveTargetKind(_RoleAiConfig config, Map<String, dynamic> result) {
    final rec = result['recommended_kind']?.toString().trim() ?? '';
    final normalizedRec = switch (rec) {
      'student' => 'assignment',
      'press' => 'question',
      'parliament' => 'issue',
      _ => rec,
    };
    const supportedKinds = {
      'research',
      'pilot',
      'lesson',
      'field',
      'assignment',
      'question',
      'issue',
      'output',
      'support',
    };
    if (config.kind.isNotEmpty && supportedKinds.contains(config.kind)) {
      return config.kind;
    }
    if (supportedKinds.contains(normalizedRec)) {
      return normalizedRec;
    }
    return 'research';
  }

  Map<String, dynamic> _buildPrefillFieldsForKind(
    String kind,
    Map<String, dynamic> r,
  ) {
    final summary = r['summary']?.toString().trim() ?? '';
    final input = r['input']?.toString().trim() ?? '';
    final gap = r['evidence_gap']?.toString().trim() ?? '';
    final implications = r['policy_implications']?.toString().trim() ?? '';
    final points = (r['key_points'] as List?)
            ?.map((e) => e.toString().trim())
            .where((s) => s.isNotEmpty)
            .toList() ??
        <String>[];

    final summaryBuffer = StringBuffer();
    if (summary.isNotEmpty) {
      summaryBuffer.writeln(summary);
    } else if (input.isNotEmpty) {
      summaryBuffer.writeln(input);
    }
    if (points.isNotEmpty) {
      if (summaryBuffer.isNotEmpty) summaryBuffer.writeln();
      summaryBuffer.writeln('محورهای کلیدی:');
      for (final p in points) {
        summaryBuffer.writeln('• $p');
      }
    }
    final compiledSummary = summaryBuffer.toString().trim();

    final evidenceBuffer = StringBuffer();
    if (input.isNotEmpty) {
      evidenceBuffer.writeln('ورودی اولیه: $input');
    }
    if (gap.isNotEmpty) {
      if (evidenceBuffer.isNotEmpty) evidenceBuffer.writeln();
      evidenceBuffer.writeln('شواهد و موارد نیازمند بررسی: $gap');
    }
    final compiledEvidence = evidenceBuffer.toString().trim();

    switch (kind) {
      case 'research':
        return {
          'summary': compiledSummary,
          if (compiledEvidence.isNotEmpty) 'evidence': compiledEvidence,
          if (implications.isNotEmpty) 'use': implications,
        };
      case 'pilot':
        return {
          'summary': compiledSummary,
          if (implications.isNotEmpty) 'needs': implications,
          if (gap.isNotEmpty) 'measure': gap,
        };
      case 'lesson':
        return {
          'summary': compiledSummary,
          if (input.isNotEmpty) 'action': input,
          if (implications.isNotEmpty) 'lesson': implications,
        };
      case 'field':
        return {
          'summary': compiledSummary,
          if (compiledEvidence.isNotEmpty) 'evidence': compiledEvidence,
          if (implications.isNotEmpty) 'suggestion': implications,
        };
      case 'assignment':
        return {
          'summary': compiledSummary,
          if (gap.isNotEmpty) 'question': gap,
        };
      case 'question':
        return {
          'summary': compiledSummary,
          if (compiledEvidence.isNotEmpty) 'source': compiledEvidence,
        };
      case 'issue':
        return {
          'summary': compiledSummary,
          if (compiledEvidence.isNotEmpty) 'evidence': compiledEvidence,
          if (implications.isNotEmpty) 'output': implications,
        };
      case 'output':
        return {
          'summary': compiledSummary,
          if (compiledEvidence.isNotEmpty) 'evidence': compiledEvidence,
        };
      case 'support':
        return {
          'summary': compiledSummary,
          if (implications.isNotEmpty) 'capacity': implications,
        };
      default:
        return {'summary': compiledSummary};
    }
  }

  void _useInDraft(SharafRole role) {
    if (_result == null) return;
    final config = _getConfig(role);
    final targetKind = _resolveTargetKind(config, _result!);
    final structuredTitle =
        _result!['structured_title']?.toString().trim() ?? '';
    final topic = _result!['topic']?.toString().trim() ?? '';
    final prefillTitle = structuredTitle.isNotEmpty ? structuredTitle : topic;

    SharafNav.push(
      context,
      SharafFormScreen(
        issueId: _selectedIssueId.isNotEmpty ? _selectedIssueId : 'water',
        issueTitle: _selectedIssueTitle.isNotEmpty
            ? _selectedIssueTitle
            : _selectedIssueId,
        kind: targetKind,
        initialTitle: prefillTitle.isNotEmpty ? prefillTitle : null,
        initialFields: _buildPrefillFieldsForKind(targetKind, _result!),
        repository: _repo,
      ),
    );

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'پیش‌نویس با داده‌های دستیار آماده شد؛ شواهد را مرور و تکمیل کنید.',
          style: TextStyle(fontFamily: 'Vazirmatn'),
        ),
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _showRoleGuideSheet(_RoleAiConfig config, SharafRole role) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: const Color(0xFFD1DDD7),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'راهنمای تخصصی ${role.shortTitle.isNotEmpty ? role.shortTitle : role.titleFa}',
                      style: const TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F1E19),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'گام‌های پیشنهادی تدوین',
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF08775F),
                      ),
                    ),
                    const SizedBox(height: 6),
                    ...config.steps.map(
                      (s) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('• ',
                                style: TextStyle(
                                    color: Color(0xFF08775F),
                                    fontWeight: FontWeight.bold)),
                            Expanded(
                              child: Text(
                                s,
                                style: const TextStyle(
                                  fontFamily: 'Vazirmatn',
                                  fontSize: 12.5,
                                  height: 1.6,
                                  color: Color(0xFF2D4D54),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'نکات کلیدی کیفیت متن',
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF316A96),
                      ),
                    ),
                    const SizedBox(height: 6),
                    ...config.labTips.map(
                      (tip) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Iconsax.tick_circle_copy,
                                size: 15, color: Color(0xFF316A96)),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                tip,
                                style: const TextStyle(
                                  fontFamily: 'Vazirmatn',
                                  fontSize: 12.5,
                                  height: 1.6,
                                  color: Color(0xFF2D4D54),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _showSavedDraftsSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Directionality(
              textDirection: TextDirection.rtl,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 14, 18, 22),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: const Color(0xFFD1DDD7),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          const Icon(Iconsax.archive_book_copy,
                              size: 20, color: Color(0xFF08775F)),
                          const SizedBox(width: 8),
                          Text(
                            'پیش‌نویس‌های هوشمند ذخیره‌شده (${_savedDrafts.length})',
                            style: const TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F1E19),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (_savedDrafts.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 24),
                          child: Center(
                            child: Text(
                              'هنوز تحلیل ذخیره‌شده‌ای وجود ندارد.',
                              style: TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 12.5,
                                color: Color(0xFF6B8A7E),
                              ),
                            ),
                          ),
                        )
                      else
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxHeight: 380),
                          child: ListView.separated(
                            shrinkWrap: true,
                            itemCount: _savedDrafts.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 8),
                            itemBuilder: (_, index) {
                              final item = _savedDrafts[index];
                              final draftId = item['draft_id'] as int? ?? 0;
                              final title = item['structured_title']?.toString() ??
                                  item['topic']?.toString() ??
                                  '';
                              final issueLabel = item['issue_title']?.toString() ?? '';
                              final summary = item['summary']?.toString() ?? '';
                              return InkWell(
                                borderRadius: BorderRadius.circular(14),
                                onTap: () {
                                  Navigator.pop(ctx);
                                  _restoreDraft(item);
                                },
                                child: Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF6FAF8),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                        color: const Color(0xFFD6EBE4)),
                                  ),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              title,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontFamily: 'Vazirmatn',
                                                fontSize: 13,
                                                fontWeight: FontWeight.w800,
                                                color: Color(0xFF0F1E19),
                                              ),
                                            ),
                                            if (issueLabel.isNotEmpty) ...[
                                              const SizedBox(height: 3),
                                              Text(
                                                issueLabel,
                                                style: const TextStyle(
                                                  fontFamily: 'Vazirmatn',
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w600,
                                                  color: Color(0xFF08775F),
                                                ),
                                              ),
                                            ],
                                            if (summary.isNotEmpty) ...[
                                              const SizedBox(height: 4),
                                              Text(
                                                summary,
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontFamily: 'Vazirmatn',
                                                  fontSize: 11.5,
                                                  color: Color(0xFF537067),
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                      if (draftId > 0)
                                        IconButton(
                                          tooltip: 'حذف پیش‌نویس',
                                          icon: const Icon(
                                            Iconsax.trash_copy,
                                            size: 18,
                                            color: Color(0xFFDC2626),
                                          ),
                                          onPressed: () async {
                                            await _deleteDraft(draftId);
                                            setSheetState(() {});
                                          },
                                        ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    bool hasAuthProvider = true;
    try {
      context.read<SharafAuthCubit>();
    } catch (_) {
      hasAuthProvider = false;
    }

    if (hasAuthProvider) {
      return _buildScreen(context);
    }

    return BlocProvider(
      create: (_) => SharafAuthCubit(_repo)..checkAuth(),
      child: Builder(builder: _buildScreen),
    );
  }

  Widget _buildScreen(BuildContext context) {
    final authState = context.watch<SharafAuthCubit>().state;
    final SharafRole role =
        authState is SharafAuthenticated ? authState.role : SharafRole.officialRoles.first;

    final config = _getConfig(role);
    if (!_hasCustomTopic &&
        (_topicController.text.isEmpty ||
            _topicController.text == _lastAppliedDefaultFocus) &&
        _topicController.text != config.defaultFocus) {
      _topicController.text = config.defaultFocus;
      _lastAppliedDefaultFocus = config.defaultFocus;
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF4F8F6),
        body: SafeArea(
          bottom: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SharafBackHeader(
                  title: 'دستیار من',
                  onBack: () {
                    if (Navigator.of(context).canPop()) {
                      Navigator.of(context).pop();
                    }
                  },
                ),
                const SizedBox(height: 15),

                // کارت معرفی نقش در دستیار
                Container(
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                      colors: [Color(0xFFEEF8F2), Color(0xFFFFF8E3)],
                    ),
                    border: Border.all(color: const Color(0xFFDCECE3)),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              config.aiTitle,
                              style: const TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 16.5,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF173B42),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              config.aiHelp,
                              style: const TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 11,
                                color: Color(0xFF5D7777),
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Image.asset(
                        'assets/images/sharaf/ai.webp',
                        width: 68,
                        height: 68,
                        fit: BoxFit.contain,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // نوار توضیح عملکرد واقعی دستیار
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0F6FC),
                    border: Border.all(color: const Color(0xFFDCE9F3)),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: const Text(
                    'دستیار هوشمند پارلینک متن شما را پردازش کرده و صورت‌بندی سیاستی، محورهای کلیدی و شکاف‌های نیازمند بررسی را تدوین می‌کند.',
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 10.5,
                      color: Color(0xFF517589),
                      height: 1.55,
                    ),
                  ),
                ),

                // نوار پیش‌نویس‌های ابری ذخیره‌شده
                if (_savedDrafts.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _restoreDraft(_savedDrafts.first),
                          icon: const Icon(Iconsax.document_text_copy,
                              size: 17, color: Color(0xFF08775F)),
                          label: Text(
                            'بازکردن آخرین پیش‌نویس (${_savedDrafts.first['topic']})',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF08775F),
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            backgroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 11),
                            side: const BorderSide(color: Color(0xFFCCDCD0)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(13),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton(
                        onPressed: _showSavedDraftsSheet,
                        style: OutlinedButton.styleFrom(
                          backgroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 11),
                          side: const BorderSide(color: Color(0xFFCCDCD0)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(13),
                          ),
                        ),
                        child: Text(
                          'تاریخچه (${_savedDrafts.length})',
                          style: const TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF173B42),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],

                const SizedBox(height: 15),

                // انتخاب حالت تحلیل
                SharafAiModeSelector(
                  selectedMode: _selectedMode,
                  modeTitles: config.prompts,
                  onModeSelected: (mode) {
                    setState(() {
                      _selectedMode = mode;
                      _result = null;
                      _isDraftSyncedBanner = false;
                    });
                  },
                ),

                const SizedBox(height: 16),

                // ۱. مسئله راهبردی مرتبط
                const Text(
                  'این متن برای کدام مسئله است؟',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF173B42),
                  ),
                ),
                const SizedBox(height: 6),
                _buildIssueSelector(),

                const SizedBox(height: 15),

                // ۲. موضوع کار شما
                const Text(
                  'موضوع کار شما',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF173B42),
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: _topicController,
                  onChanged: (_) => _hasCustomTopic = true,
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 13,
                    color: Color(0xFF173B42),
                  ),
                  decoration: InputDecoration(
                    fillColor: Colors.white,
                    filled: true,
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: Color(0xFFCCD9CE)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: Color(0xFFCCD9CE)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide:
                          const BorderSide(color: Color(0xFF08775F), width: 1.5),
                    ),
                  ),
                ),

                const SizedBox(height: 15),

                // ۳. متن، مشاهده یا پرسش
                const Text(
                  'متن، مشاهده یا پرسشی که می‌خواهید مرور کنید',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF173B42),
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: _textController,
                  minLines: 4,
                  maxLines: 7,
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 12.5,
                    color: Color(0xFF173B42),
                  ),
                  decoration: InputDecoration(
                    hintText: 'خلاصه‌ای از موضوع و اطلاعات موجود…',
                    hintStyle: const TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 12,
                      color: Color(0xFF8DA3A6),
                    ),
                    fillColor: Colors.white,
                    filled: true,
                    contentPadding: const EdgeInsets.all(12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: Color(0xFFCCD9CE)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: Color(0xFFCCD9CE)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide:
                          const BorderSide(color: Color(0xFF08775F), width: 1.5),
                    ),
                  ),
                ),
                const SizedBox(height: 8),

                const Text(
                  'منبع و موارد نامعلوم را هم بنویسید. متن را پیش از استفاده مرور کنید.',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 10.5,
                    color: Color(0xFF627B7E),
                  ),
                ),

                const SizedBox(height: 16),

                // دکمه ارسال به سرویس تحلیل هوشمند
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _isBusy ? null : _handleGenerate,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF08775F),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13),
                      ),
                    ),
                    child: _isBusy
                        ? const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              ),
                              SizedBox(width: 8),
                              Text(
                                'در حال تحلیل و تدوین پیشنهاد…',
                                style: TextStyle(
                                  fontFamily: 'Vazirmatn',
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          )
                        : const Text(
                            'دریافت تحلیل و صورت‌بندی هوشمند',
                            style: TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
                ),

                // کارت نتیجه تحلیل هوش مصنوعی
                if (_result != null) ...[
                  const SizedBox(height: 18),
                  _buildAiResultCard(role, config, _result!),
                ],

                const SizedBox(height: 30),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildIssueSelector() {
    if (_isLoadingIssues && _issues.isEmpty) {
      return Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFCCD9CE)),
        ),
        child: const Row(
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Color(0xFF08775F),
              ),
            ),
            SizedBox(width: 10),
            Text(
              'در حال بارگذاری مسائل راهبردی…',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 12,
                color: Color(0xFF627B7E),
              ),
            ),
          ],
        ),
      );
    }

    if (_issues.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFE5C8C8)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                _issuesError ?? 'فهرست مسائل راهبردی در دسترس نیست.',
                style: const TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 12,
                  color: Color(0xFF8C3B3B),
                ),
              ),
            ),
            TextButton(
              onPressed: _loadIssues,
              child: const Text(
                'تلاش مجدد',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final currentValue = _issues.any((i) => i.id == _selectedIssueId)
        ? _selectedIssueId
        : _issues.first.id;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFCCD9CE)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          isExpanded: true,
          value: currentValue,
          icon: const Icon(Icons.keyboard_arrow_down, color: Color(0xFF173B42)),
          items: _issues.map((issue) {
            return DropdownMenuItem<String>(
              value: issue.id,
              child: Text(
                issue.titleFa,
                style: const TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF173B42),
                ),
              ),
            );
          }).toList(),
          onChanged: (val) {
            if (val == null) return;
            setState(() {
              _selectedIssueId = val;
              final match = _issues.where((i) => i.id == val).firstOrNull;
              _selectedIssueTitle = match?.titleFa ?? val;
            });
          },
        ),
      ),
    );
  }

  Widget _buildAiResultCard(
    SharafRole role,
    _RoleAiConfig config,
    Map<String, dynamic> r,
  ) {
    final structuredTitle = r['structured_title']?.toString() ?? '';
    final summary = r['summary']?.toString() ?? '';
    final points = (r['key_points'] as List?)
            ?.map((e) => e.toString())
            .toList() ??
        <String>[];
    final evidenceGap = r['evidence_gap']?.toString() ?? '';
    final policyImplications = r['policy_implications']?.toString() ?? '';
    final engine = r['engine']?.toString() ?? '';
    final engineLabel = engine == 'policy_heuristic_fallback'
        ? 'تحلیل ساختاری پشتیبان'
        : 'مدل هوشمند پارلینک';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white, Color(0xFFF2F8FC)],
        ),
        border: Border.all(color: const Color(0xFFD7E7F1)),
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEAF3FF),
                        borderRadius: BorderRadius.circular(7),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.auto_awesome,
                              size: 13, color: Color(0xFF316A96)),
                          const SizedBox(width: 4),
                          Text(
                            'تحلیل ساختاریافته · $engineLabel',
                            style: const TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF316A96),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_isDraftSyncedBanner)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8F6F1),
                          borderRadius: BorderRadius.circular(7),
                        ),
                        child: const Text(
                          'ذخیره‌شده در حساب',
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0D5C4A),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'کپی متن پیشنهاد',
                onPressed: () {
                  final buf = StringBuffer()
                    ..writeln(structuredTitle)
                    ..writeln()
                    ..writeln(summary);
                  for (final pt in points) {
                    buf.writeln('- $pt');
                  }
                  if (evidenceGap.isNotEmpty) {
                    buf
                      ..writeln()
                      ..writeln('نیازمند بررسی: $evidenceGap');
                  }
                  if (policyImplications.isNotEmpty) {
                    buf
                      ..writeln()
                      ..writeln('پیامد سیاستی: $policyImplications');
                  }
                  Clipboard.setData(ClipboardData(text: buf.toString().trim()));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'تحلیل در کلیپ‌بورد کپی شد.',
                        style: TextStyle(fontFamily: 'Vazirmatn'),
                      ),
                      duration: Duration(seconds: 1),
                    ),
                  );
                },
                icon: const Icon(Iconsax.copy_copy,
                    size: 18, color: Color(0xFF316A96)),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // عنوان ساختاریافته
          Text(
            structuredTitle,
            style: const TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: Color(0xFF173B42),
            ),
          ),
          const SizedBox(height: 10),

          // جمع‌بندی تحلیلی
          if (summary.isNotEmpty) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: const Color(0xFFF0FDF4),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFBBF7D0)),
              ),
              child: Text(
                summary,
                style: const TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 12,
                  height: 1.75,
                  color: Color(0xFF14532D),
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],

          // متن ورودی کاربر
          const Text(
            'آنچه از متن شما دریافت شد',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: Color(0xFF173B42),
            ),
          ),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFEAF3FC).withAlpha(128),
              borderRadius: BorderRadius.circular(9),
              border: const Border(
                right: BorderSide(color: Color(0xFF99BFDF), width: 3),
              ),
            ),
            child: Text(
              r['input']?.toString() ?? '',
              style: const TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 11.5,
                color: Color(0xFF2D4D54),
                height: 1.6,
              ),
            ),
          ),
          const SizedBox(height: 14),

          // محورهای کلیدی
          if (points.isNotEmpty) ...[
            const Text(
              'محورها و شواهد کلیدی',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFF173B42),
              ),
            ),
            const SizedBox(height: 6),
            ...points.map((pt) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '• ',
                      style: TextStyle(
                        color: Color(0xFF08775F),
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        pt,
                        style: const TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 12,
                          height: 1.75,
                          color: Color(0xFF2D4D54),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 12),
          ],

          // موارد نیازمند بررسی
          if (evidenceGap.isNotEmpty) ...[
            const Text(
              'چه چیزی باید روشن‌تر شود؟',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFF173B42),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              evidenceGap,
              style: const TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 12,
                height: 1.75,
                color: Color(0xFF2D4D54),
              ),
            ),
            const SizedBox(height: 12),
          ],

          // پیامدهای سیاستی و گام بعدی
          if (policyImplications.isNotEmpty) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF3F6F9),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Iconsax.judge_copy,
                          size: 15, color: Color(0xFF173B42)),
                      SizedBox(width: 6),
                      Text(
                        'پیامدهای سیاستی و گام بعدی',
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF173B42),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    policyImplications,
                    style: const TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 11.5,
                      height: 1.65,
                      color: Color(0xFF2D4D54),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],

          // دکمه تعاملی راهنمای نقش
          InkWell(
            onTap: () => _showRoleGuideSheet(config, role),
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFE9F2FB),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Iconsax.book_1_copy, size: 14, color: Color(0xFF326B93)),
                  SizedBox(width: 6),
                  Text(
                    'دیدن راهنمای تخصصیِ این نقش',
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 10.5,
                      color: Color(0xFF326B93),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),

          const Text(
            'پیشنهاد دستیار هوشمند صرفاً برای کمک به صورت‌بندی است؛ استناد به منابع معتبر و مسئولیت ارسال با شماست.',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 10,
              color: Color(0xFF688176),
              height: 1.5,
            ),
          ),
          const SizedBox(height: 14),

          // دکمه استفاده در فرم پیش‌نویس
          Container(
            width: double.infinity,
            height: 44,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFFFDD8B), Color(0xFFFFD26F)],
              ),
              borderRadius: BorderRadius.circular(13),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFD49B2A).withAlpha(40),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => _useInDraft(role),
                borderRadius: BorderRadius.circular(13),
                child: const Center(
                  child: Text(
                    'استفاده در پیش‌نویس من',
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF493D14),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 9),

          // دکمه ثانویه همگام‌سازی و ذخیره در حساب
          Container(
            width: double.infinity,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: const Color(0xFFCCDCD0)),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: _confirmSaveDraftForLater,
                borderRadius: BorderRadius.circular(13),
                child: const Center(
                  child: Text(
                    'ذخیرهٔ پیشنهاد برای بعد',
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF08775F),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
