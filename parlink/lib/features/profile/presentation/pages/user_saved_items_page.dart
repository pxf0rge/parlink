import 'package:flutter/material.dart';
import 'package:parlink/core/network/api_exception.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/utils/persian_digits.dart';
import 'package:parlink/core/widgets/parlink_app_bar.dart';
import 'package:parlink/features/suggestions/data/suggestions_repository.dart';
import 'package:parlink/features/suggestions/domain/models/suggestion_models.dart';
import 'package:parlink/features/suggestions/presentation/pages/suggestion_details_page.dart';

/// صفحه ذخیره‌ها و نشان‌شده‌های کاربر (مورد ۱۶)
class UserSavedItemsPage extends StatefulWidget {
  const UserSavedItemsPage({super.key});

  @override
  State<UserSavedItemsPage> createState() => _UserSavedItemsPageState();
}

class _UserSavedItemsPageState extends State<UserSavedItemsPage> {
  final _repo = SuggestionsRepository();
  bool _loading = true;
  String? _errorMessage;
  List<Suggestion> _savedSuggestions = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _errorMessage = null;
    });

    try {
      final list = await _repo.fetchSaved();
      if (!mounted) return;
      setState(() {
        _savedSuggestions = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e is ApiException ? e.message : 'خطا در بارگذاری ذخیره‌ها.';
        _loading = false;
      });
    }
  }

  Future<void> _unsaveItem(String id) async {
    try {
      await _repo.unsave(id);
      if (!mounted) return;
      setState(() {
        _savedSuggestions.removeWhere((s) => s.id == id);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('پیشنهاد از ذخیره‌ها حذف شد.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e is ApiException ? e.message : 'خطا در حذف ذخیره.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: parlinkAppBar(
          context,
          title: 'ذخیره‌ها',
        ),
        body: RefreshIndicator(
          onRefresh: _load,
          color: AppColors.primary,
          child: _buildBody(),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline_rounded, size: 48, color: Colors.redAccent),
              const SizedBox(height: 12),
              Text(
                _errorMessage!,
                style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 13, color: Colors.redAccent),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: _load,
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: const Text('تلاش مجدد'),
              ),
            ],
          ),
        ),
      );
    }

    if (_savedSuggestions.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(height: MediaQuery.of(context).size.height * 0.25),
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: const BoxDecoration(
                      color: Color(0xFFDCF5ED),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.bookmark_outline_rounded, size: 36, color: Color(0xFF0F5B44)),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'هیچ موردی ذخیره نشده است',
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F2925),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'پیشنهادها و طرح‌هایی که با آیکون نشان ذخیره می‌کنید، برای دسترسی سریع در این بخش نمایش داده می‌شوند.',
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 12,
                      color: Color(0xFF64748B),
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      itemCount: _savedSuggestions.length,
      itemBuilder: (context, index) {
        final item = _savedSuggestions[index];
        return _buildSavedCard(item);
      },
    );
  }

  Widget _buildSavedCard(Suggestion item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => SuggestionDetailsPage(suggestion: item),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.bookmark_rounded, size: 12, color: Color(0xFF0F5B44)),
                          const SizedBox(width: 4),
                          Text(
                            'ذخیره‌شده',
                            style: const TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0F5B44),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.bookmark_remove_outlined, size: 20, color: Color(0xFF94A3B8)),
                      tooltip: 'حذف از ذخیره‌ها',
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      onPressed: () => _unsaveItem(item.id),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  item.title,
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F2925),
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (item.description.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    item.description,
                    style: const TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 12,
                      height: 1.5,
                      color: Color(0xFF64748B),
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: 10),
                Row(
                  children: [
                    Text(
                      '${PersianDigits.toPersian(item.supportCount)} حمایت',
                      style: const TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 11.5,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    const Spacer(),
                    const Text(
                      'مشاهده جزئیات',
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F5B44),
                      ),
                    ),
                    const SizedBox(width: 2),
                    const Icon(Icons.arrow_back_ios_new_rounded, size: 10, color: Color(0xFF0F5B44)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
