import 'package:flutter/material.dart';
import 'package:parlink/core/widgets/verified_seal.dart';
import 'package:parlink/features/representatives/presentation/pages/representative_section_pages.dart';
import 'package:parlink/features/representatives/presentation/pages/representatives_page.dart';

class ConversationItem {
  const ConversationItem({
    required this.id,
    required this.officeName,
    required this.repId,
    required this.lastMessage,
    required this.time,
    this.isVerified = true,
    this.tag,
    this.unreadCount = 0,
    this.isArchived = false,
  });

  final String id;
  final String officeName;
  final int repId;
  final String lastMessage;
  final String time;
  final bool isVerified;
  final String? tag;
  final int unreadCount;
  final bool isArchived;
}

/// صندوق گفتگوها با دفاتر نمایندگان (SCR_01)
class OfficeConversationsInboxPage extends StatefulWidget {
  const OfficeConversationsInboxPage({super.key});

  @override
  State<OfficeConversationsInboxPage> createState() =>
      _OfficeConversationsInboxPageState();
}

class _OfficeConversationsInboxPageState
    extends State<OfficeConversationsInboxPage> {
  final _searchController = TextEditingController();
  int _tabIndex = 0; // 0: همه, 1: خوانده‌نشده, 2: بایگانی

  final List<ConversationItem> _conversations = [
    const ConversationItem(
      id: 'chat_maryam_rad',
      officeName: 'دفتر مریم راد',
      repId: 101,
      tag: 'دفتر منتخب شما',
      lastMessage: 'برای بررسی موضوع، می‌توانید درخواست ثبت کنید.',
      time: '۰۹:۲۲',
      unreadCount: 1,
    ),
    const ConversationItem(
      id: 'chat_reza_kazemi',
      officeName: 'دفتر رضا کاظمی',
      repId: 102,
      lastMessage: 'زمان‌های ملاقات را از بخش ملاقات ببینید.',
      time: 'دیروز',
      unreadCount: 0,
    ),
    const ConversationItem(
      id: 'chat_zahra_mehr',
      officeName: 'دفتر زهرا مهر',
      repId: 103,
      lastMessage: 'شما: سپاس از راهنمایی شما.',
      time: '۳ روز پیش',
      unreadCount: 0,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openChat(ConversationItem item) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RepresentativeOfficeChatPage(
          representativeName: item.officeName.replaceAll('دفتر ', ''),
          representativeId: item.repId,
        ),
      ),
    );
  }

  void _openNewChat() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const RepresentativesPage(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim();

    var filtered = _conversations.where((c) {
      if (_tabIndex == 1 && c.unreadCount == 0) return false;
      if (_tabIndex == 2 && !c.isArchived) return false;
      if (query.isNotEmpty) {
        return c.officeName.contains(query) || c.lastMessage.contains(query);
      }
      return true;
    }).toList();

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
          title: const Column(
            children: [
              Text(
                'گفتگو با دفتر',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F2925),
                ),
              ),
              SizedBox(height: 2),
              Text(
                'پیام‌های شما به دفتر نماینده‌ها',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 11,
                  color: Color(0xFF64748B),
                ),
              ),
            ],
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(left: 12),
              child: Image.asset(
                'assets/images/branding/parlink_logo.png',
                height: 26,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const Icon(Icons.hub_rounded, color: Color(0xFF055B53)),
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // فیلد جستجو
                      Container(
                        height: 46,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: TextField(
                          controller: _searchController,
                          style: const TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 13,
                            color: Color(0xFF0F2925),
                          ),
                          decoration: const InputDecoration(
                            hintText: 'نام دفتر یا متن پیام',
                            hintStyle: TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 12.5,
                              color: Color(0xFF94A3B8),
                            ),
                            prefixIcon: Icon(Icons.search_rounded, size: 20, color: Color(0xFF055B53)),
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),

                      // تب‌های کپسولی (همه / خوانده‌نشده / بایگانی)
                      _buildSegmentedFilterBar(),
                      const SizedBox(height: 14),

                      // لیست گفتگوها
                      if (filtered.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(32),
                          child: Center(
                            child: Text(
                              'گفتگویی در این بخش وجود ندارد.',
                              style: TextStyle(fontFamily: 'Vazirmatn', color: Color(0xFF64748B), fontSize: 13),
                            ),
                          ),
                        )
                      else
                        for (final item in filtered) ...[
                          _buildConversationCard(item),
                          const SizedBox(height: 10),
                        ],

                      const SizedBox(height: 16),
                      // تصویرسازی ۳بعدی فوتر
                      Center(
                        child: Column(
                          children: [
                            Image.asset(
                              'assets/illustrations/3d_speech_bubbles_footer.png',
                              width: 110,
                              height: 110,
                              fit: BoxFit.contain,
                              errorBuilder: (_, _, _) => const Icon(
                                Icons.forum_outlined,
                                size: 50,
                                color: Color(0xFF055B53),
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'گفتگوها را از همین‌جا ادامه دهید.',
                              style: TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 12,
                                color: Color(0xFF94A3B8),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ),

              // دکمه چسبان گفتگوی جدید
              Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
                ),
                child: SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: FilledButton.icon(
                    onPressed: _openNewChat,
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF055B53),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    icon: const Icon(Icons.add_rounded, size: 20),
                    label: const Text(
                      'گفتگوی جدید',
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSegmentedFilterBar() {
    final tabs = ['همه', 'خوانده‌نشده', 'بایگانی'];

    return Container(
      height: 42,
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(999),
      ),
      padding: const EdgeInsets.all(3),
      child: Row(
        children: [
          for (var i = 0; i < tabs.length; i++) ...[
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _tabIndex = i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  decoration: BoxDecoration(
                    color: _tabIndex == i ? const Color(0xFFDCF5ED) : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                    border: _tabIndex == i
                        ? Border.all(color: const Color(0xFF055B53), width: 1.2)
                        : null,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    tabs[i],
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 12,
                      fontWeight: _tabIndex == i ? FontWeight.w800 : FontWeight.w600,
                      color: _tabIndex == i ? const Color(0xFF055B53) : const Color(0xFF475569),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildConversationCard(ConversationItem item) {
    return InkWell(
      onTap: () => _openChat(item),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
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
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // آواتار دفتر
            Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(
                color: Color(0xFFDCF5ED),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                item.officeName.contains('مریم') ? 'م' : (item.officeName.contains('رضا') ? 'ر' : 'ز'),
                style: const TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF055B53),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        item.officeName,
                        style: const TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F2925),
                        ),
                      ),
                      const SizedBox(width: 4),
                      if (item.isVerified) const VerifiedSeal(size: 15),
                      const Spacer(),
                      Text(
                        item.time,
                        style: const TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 11,
                          color: Color(0xFF94A3B8),
                        ),
                      ),
                    ],
                  ),
                  if (item.tag != null) ...[
                    const SizedBox(height: 3),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFDCF5ED),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        item.tag!,
                        style: const TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF055B53),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.lastMessage,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 12.5,
                            color: item.unreadCount > 0 ? const Color(0xFF0F2925) : const Color(0xFF64748B),
                            fontWeight: item.unreadCount > 0 ? FontWeight.w700 : FontWeight.w500,
                          ),
                        ),
                      ),
                      if (item.unreadCount > 0)
                        Container(
                          width: 18,
                          height: 18,
                          decoration: const BoxDecoration(
                            color: Color(0xFF055B53),
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            item.unreadCount.toString(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
