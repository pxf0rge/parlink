import 'package:flutter/material.dart';
import 'package:parlink/features/sharaf/domain/entities/sharaf_role.dart';
import 'package:parlink/features/sharaf/domain/repositories/sharaf_repository.dart';

class SharafMemberManagementDialog extends StatefulWidget {
  final SharafRepository repository;

  const SharafMemberManagementDialog({
    super.key,
    required this.repository,
  });

  static Future<void> show(BuildContext context, SharafRepository repository) {
    return showDialog(
      context: context,
      builder: (ctx) => SharafMemberManagementDialog(repository: repository),
    );
  }

  @override
  State<SharafMemberManagementDialog> createState() => _SharafMemberManagementDialogState();
}

class _SharafMemberManagementDialogState extends State<SharafMemberManagementDialog> {
  final TextEditingController _searchCtrl = TextEditingController();
  List<Map<String, dynamic>> _users = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchUsers();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchUsers([String? query]) async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final list = await widget.repository.searchUsers(query: query);
      if (mounted) {
        setState(() {
          _users = list;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'خطا در بارگذاری اعضا: $e';
          _isLoading = false;
        });
      }
    }
  }

  void _showRolePromotionSheet(Map<String, dynamic> user) {
    final int userId = (user['id'] as num).toInt();
    final String currentRoleId = user['role_id'] as String? ?? 'expert';
    String selectedRole = currentRoleId;

    final roles = [
      {'id': 'workgroup_lead', 'title': 'سرگروه کارگروه / هماهنگ‌کننده'},
      {'id': 'academia', 'title': 'پژوهشگر دانشگاهی'},
      {'id': 'innovation', 'title': 'نوآور فناوری'},
      {'id': 'expert', 'title': 'کارشناس دستگاه اجرایی'},
      {'id': 'ngo', 'title': 'فعال تشکل مردم‌نهاد'},
      {'id': 'media', 'title': 'خبرنگار و دیده‌بان رسانه‌ای'},
      {'id': 'student', 'title': 'دانشجو و دستیار پژوهشی'},
    ];

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'ارتقای نقش کاربر: ${user['full_name'] ?? ''}',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'سازمان: ${user['organization'] ?? 'نامشخص'} | نقش فعلی: ${user['role_title'] ?? currentRoleId}',
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                  ),
                  const SizedBox(height: 16),
                  const Text('نقش جدید را انتخاب کنید:', style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: selectedRole,
                    items: roles.map((r) {
                      return DropdownMenuItem<String>(
                        value: r['id'],
                        child: Text(r['title']!),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setSheetState(() => selectedRole = val);
                      }
                    },
                    decoration: InputDecoration(
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: () async {
                      Navigator.pop(sheetCtx);
                      await _executePromotion(userId, selectedRole);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue.shade700,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: const Text('ثبت و تأیید ارتقای نقش'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _executePromotion(int userId, String newRoleId) async {
    setState(() => _isLoading = true);
    try {
      await widget.repository.promoteUserRole(userId, newRoleId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('نقش کاربر با موفقیت در سامانه ارتقا یافت')),
        );
        _fetchUsers(_searchCtrl.text);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطا در ارتقای نقش: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 550, maxHeight: 600),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.admin_panel_settings_rounded, color: Colors.blue),
                      SizedBox(width: 8),
                      Text(
                        'مدیریت اعضا و ارتقای نقش',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _searchCtrl,
                decoration: InputDecoration(
                  hintText: 'جستجوی کاربر بر اساس نام یا سازمان...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.arrow_forward),
                    onPressed: () => _fetchUsers(_searchCtrl.text),
                  ),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
                onSubmitted: (val) => _fetchUsers(val),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null
                        ? Center(child: Text(_error!, style: const TextStyle(color: Colors.red)))
                        : _users.isEmpty
                            ? const Center(child: Text('کاربری با این مشخصات یافت نشد'))
                            : ListView.separated(
                                itemCount: _users.length,
                                separatorBuilder: (_, _) => const Divider(height: 1),
                                itemBuilder: (ctx, idx) {
                                  final u = _users[idx];
                                  final role = SharafRole.findById(u['role_id'] as String? ?? 'expert');
                                  return ListTile(
                                    leading: CircleAvatar(
                                      backgroundColor: Colors.blue.shade50,
                                      child: Text(
                                        (u['full_name'] as String? ?? 'ک').characters.first,
                                        style: TextStyle(color: Colors.blue.shade800, fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                    title: Text(u['full_name'] as String? ?? 'بدون نام'),
                                    subtitle: Text(
                                      '${u['organization'] ?? 'مستقل'} • ${role.titleFa}',
                                      style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                                    ),
                                    trailing: OutlinedButton(
                                      onPressed: () => _showRolePromotionSheet(u),
                                      style: OutlinedButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                        minimumSize: Size.zero,
                                      ),
                                      child: const Text('تغییر نقش', style: TextStyle(fontSize: 12)),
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
  }
}
