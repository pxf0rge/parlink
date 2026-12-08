import 'package:flutter/material.dart';
import 'package:parlink/core/datetime/jalali_dates.dart';
import 'package:parlink/core/network/api_exception.dart';
import 'package:parlink/core/utils/persian_digits.dart';
import 'package:parlink/core/widgets/app_cached_image.dart';
import 'package:parlink/core/widgets/verified_seal.dart';
import 'package:parlink/features/auth/data/auth_session_storage.dart';
import 'package:parlink/features/auth/domain/models/auth_models.dart';
import 'package:parlink/features/community/domain/community_models.dart';
import 'package:parlink/features/suggestions/data/suggestions_repository.dart';
import 'package:parlink/features/suggestions/domain/models/suggestion_models.dart';

/// صفحه مستقل گفتگو و کامنت‌های پیشنهاد (SCR-04)
class ProposalDiscussionPage extends StatefulWidget {
  const ProposalDiscussionPage({
    required this.proposalTitle,
    this.proposalCode = '',
    this.supportCount = 0,
    this.isSupported = false,
    this.suggestion,
    this.suggestionId,
    super.key,
  });

  final String proposalTitle;
  final String proposalCode;
  final int supportCount;
  final bool isSupported;
  final CommunitySuggestion? suggestion;
  final String? suggestionId;

  @override
  State<ProposalDiscussionPage> createState() => _ProposalDiscussionPageState();
}

class _ProposalDiscussionPageState extends State<ProposalDiscussionPage> {
  final _commentController = TextEditingController();
  final _repo = SuggestionsRepository();
  final _sessionStorage = AuthSessionStorage();

  late bool _isSupported;
  late int _supportCount;

  bool _loading = true;
  String? _errorMessage;
  bool _isSending = false;
  AuthUser? _currentUser;
  List<SuggestionCommentItem> _comments = [];

  String get _effectiveId {
    if (widget.suggestionId != null && widget.suggestionId!.isNotEmpty) {
      return widget.suggestionId!;
    }
    if (widget.suggestion != null && widget.suggestion!.id.isNotEmpty) {
      return widget.suggestion!.id;
    }
    if (widget.proposalCode.isNotEmpty) {
      return widget.proposalCode;
    }
    return '';
  }

  @override
  void initState() {
    super.initState();
    _isSupported = widget.isSupported;
    _supportCount = widget.supportCount;
    _loadUser();
    _loadComments();
  }

  Future<void> _loadUser() async {
    try {
      final user = await _sessionStorage.readCachedUser();
      if (mounted) {
        setState(() => _currentUser = user);
      }
    } catch (_) {}
  }

  Future<void> _loadComments() async {
    final id = _effectiveId;
    if (id.isEmpty) {
      setState(() {
        _loading = false;
        _comments = [];
      });
      return;
    }

    setState(() {
      _loading = true;
      _errorMessage = null;
    });

    try {
      final list = await _repo.fetchComments(id);
      if (mounted) {
        setState(() {
          _comments = list;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e is ApiException ? e.message : 'خطا در بارگذاری پیام‌های گفتگو.';
          _loading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _sendComment() async {
    final text = _commentController.text.trim();
    if (text.isEmpty || _isSending) return;

    final id = _effectiveId;
    if (id.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('شناسه پیشنهاد نامعتبر است.')),
      );
      return;
    }

    setState(() => _isSending = true);

    try {
      final newComment = await _repo.postComment(
        suggestionId: id,
        body: text,
      );

      if (mounted) {
        setState(() {
          _comments.add(newComment);
          _commentController.clear();
          _isSending = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSending = false);
        final msg = e is ApiException ? e.message : 'خطا در ارسال نظر.';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg)),
        );
      }
    }
  }

  Future<void> _toggleSupport() async {
    final id = _effectiveId;
    final nextState = !_isSupported;
    setState(() {
      _isSupported = nextState;
      _supportCount += nextState ? 1 : -1;
    });

    if (id.isNotEmpty) {
      try {
        if (nextState) {
          final res = await _repo.support(id);
          if (mounted) {
            setState(() {
              _isSupported = res.supportedByMe;
              _supportCount = res.supportCount;
            });
          }
        } else {
          final res = await _repo.unsupport(id);
          if (mounted) {
            setState(() {
              _isSupported = res.supportedByMe;
              _supportCount = res.supportCount;
            });
          }
        }
      } catch (_) {
        if (mounted) {
          setState(() {
            _isSupported = !nextState;
            _supportCount += nextState ? -1 : 1;
          });
        }
      }
    }
  }

  String _getUserInitial() {
    final first = _currentUser?.firstName.trim();
    if (first != null && first.isNotEmpty) {
      return first.characters.first;
    }
    final full = _currentUser?.fullName.trim();
    if (full != null && full.isNotEmpty) {
      return full.characters.first;
    }
    return 'ش';
  }

  String _formatCommentTime(String dateStr) {
    if (dateStr.isEmpty) return 'لحظاتی پیش';
    final parsed = DateTime.tryParse(dateStr);
    if (parsed == null) return dateStr;
    final diff = DateTime.now().difference(parsed);
    if (diff.inMinutes < 2) return 'لحظاتی پیش';
    if (diff.inMinutes < 60) return '${PersianDigits.toPersian(diff.inMinutes)} دقیقه پیش';
    if (diff.inHours < 24) return '${PersianDigits.toPersian(diff.inHours)} ساعت پیش';
    if (diff.inDays < 30) return '${PersianDigits.toPersian(diff.inDays)} روز پیش';
    return JalaliDates.format(parsed);
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_forward_rounded, color: Color(0xFF0F2925)),
            onPressed: () => Navigator.of(context).pop(),
          ),
          centerTitle: true,
          title: const Text(
            'گفتگوی پیشنهاد',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F2925),
            ),
          ),
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _loadComments,
                  color: const Color(0xFF0F5B44),
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildCompactSupportCard(),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'گفتگو',
                              style: TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF0F2925),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.people_outline_rounded, size: 14, color: Color(0xFF64748B)),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${PersianDigits.toPersian(_comments.length)} نظر',
                                    style: const TextStyle(
                                      fontFamily: 'Vazirmatn',
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF64748B),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (_loading)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 40),
                            child: Center(
                              child: CircularProgressIndicator(color: Color(0xFF0F5B44)),
                            ),
                          )
                        else if (_errorMessage != null)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 30),
                            child: Column(
                              children: [
                                const Icon(Icons.error_outline_rounded, size: 36, color: Colors.redAccent),
                                const SizedBox(height: 8),
                                Text(
                                  _errorMessage!,
                                  style: const TextStyle(
                                    fontFamily: 'Vazirmatn',
                                    fontSize: 13,
                                    color: Colors.redAccent,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                OutlinedButton.icon(
                                  onPressed: _loadComments,
                                  icon: const Icon(Icons.refresh_rounded, size: 16),
                                  label: const Text('تلاش مجدد'),
                                ),
                              ],
                            ),
                          )
                        else if (_comments.isEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 16),
                            margin: const EdgeInsets.symmetric(vertical: 8),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: const Color(0xFFE2E8F0)),
                            ),
                            child: const Column(
                              children: [
                                Icon(Icons.forum_outlined, size: 40, color: Color(0xFF94A3B8)),
                                SizedBox(height: 10),
                                Text(
                                  'هنوز پیامی در این گفتگو ثبت نشده است.',
                                  style: TextStyle(
                                    fontFamily: 'Vazirmatn',
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF475569),
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'اولین نفری باشید که نظر یا پیشنهاد تکمیلی خود را ارسال می‌کند.',
                                  style: TextStyle(
                                    fontFamily: 'Vazirmatn',
                                    fontSize: 11.5,
                                    color: Color(0xFF94A3B8),
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          )
                        else
                          for (final comment in _comments) ...[
                            _buildCommentCard(comment),
                            const SizedBox(height: 10),
                          ],
                      ],
                    ),
                  ),
                ),
              ),
              _buildStickyInputFooter(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCompactSupportCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Image.asset(
            'assets/images/3d/book_stack_3d.webp',
            width: 60,
            height: 60,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => const Icon(
              Icons.menu_book_rounded,
              size: 40,
              color: Color(0xFF0F5B44),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.proposalTitle,
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F2925),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: _isSupported ? const Color(0xFFE0F4EE) : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _isSupported ? Icons.check_circle_rounded : Icons.favorite_border_rounded,
                            size: 13,
                            color: _isSupported ? const Color(0xFF0F5B44) : const Color(0xFF64748B),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _isSupported ? 'حمایت کرده‌اید' : 'بدون حمایت',
                            style: TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: _isSupported ? const Color(0xFF0F5B44) : const Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '• ${PersianDigits.toPersian(_supportCount)} حمایت',
                      style: const TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 11.5,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: _toggleSupport,
            child: Text(
              _isSupported ? 'برداشتن حمایت' : 'حمایت',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: _isSupported ? const Color(0xFFB45309) : const Color(0xFF0F5B44),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCommentCard(SuggestionCommentItem comment) {
    final isOffice = comment.isOffice;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isOffice ? const Color(0xFFF0FDF4) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isOffice ? const Color(0xFFA3DEC9) : const Color(0xFFE2E8F0),
          width: isOffice ? 1.5 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (comment.authorAvatar != null && comment.authorAvatar!.isNotEmpty)
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: AppCachedNetworkImage(
                    imageUrl: comment.authorAvatar!,
                    width: 34,
                    height: 34,
                    fit: BoxFit.cover,
                    placeholder: _buildInitialsSphere(comment.authorInitial),
                    errorWidget: _buildInitialsSphere(comment.authorInitial),
                  ),
                )
              else
                _buildInitialsSphere(comment.authorInitial),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            comment.authorName,
                            style: const TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F2925),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (isOffice) ...[
                          const SizedBox(width: 4),
                          const VerifiedSeal(size: 14),
                        ],
                      ],
                    ),
                    if (comment.officeTitle != null && comment.officeTitle!.isNotEmpty)
                      Text(
                        comment.officeTitle!,
                        style: const TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 10.5,
                          color: Color(0xFF0F5B44),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
              ),
              Text(
                _formatCommentTime(comment.createdAt),
                style: const TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 11,
                  color: Color(0xFF94A3B8),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            comment.body,
            style: const TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 13,
              height: 1.6,
              color: Color(0xFF1E293B),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInitialsSphere(String initial) {
    return Container(
      width: 34,
      height: 34,
      decoration: const BoxDecoration(
        color: Color(0xFFDCF5ED),
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        initial,
        style: const TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: 14,
          fontWeight: FontWeight.w800,
          color: Color(0xFF0F5B44),
        ),
      ),
    );
  }

  Widget _buildStickyInputFooter() {
    final avatarUrl = _currentUser?.avatarUrl;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
        boxShadow: [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 8,
            offset: Offset(0, -3),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.info_outline_rounded, size: 14, color: Color(0xFF64748B)),
              SizedBox(width: 6),
              Text(
                'نظر شما برای همه دیده می‌شود.',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 11,
                  color: Color(0xFF64748B),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              // آواتار واقعی کاربر یا گوی دایره‌ای با حرف اول نام (مورد ۱۴)
              if (avatarUrl != null && avatarUrl.isNotEmpty)
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: AppCachedNetworkImage(
                    imageUrl: avatarUrl,
                    width: 36,
                    height: 36,
                    fit: BoxFit.cover,
                    placeholder: _buildUserAvatarFallback(),
                    errorWidget: _buildUserAvatarFallback(),
                  ),
                )
              else
                _buildUserAvatarFallback(),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: TextField(
                    controller: _commentController,
                    enabled: !_isSending,
                    style: const TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 13,
                      color: Color(0xFF0F2925),
                    ),
                    decoration: const InputDecoration(
                      hintText: 'نظر یا تجربۀ شما...',
                      hintStyle: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 12,
                        color: Color(0xFF94A3B8),
                      ),
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                    ),
                    onSubmitted: (_) => _sendComment(),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: _isSending ? null : _sendComment,
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: _isSending ? const Color(0xFF64748B) : const Color(0xFF0F5B44),
                    shape: BoxShape.circle,
                  ),
                  child: _isSending
                      ? const Center(
                          child: SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                          ),
                        )
                      : const Icon(
                          Icons.send_rounded,
                          color: Colors.white,
                          size: 19,
                        ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildUserAvatarFallback() {
    return Container(
      width: 36,
      height: 36,
      decoration: const BoxDecoration(
        color: Color(0xFFDCF5ED),
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        _getUserInitial(),
        style: const TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: 14,
          fontWeight: FontWeight.w800,
          color: Color(0xFF0F5B44),
        ),
      ),
    );
  }
}
