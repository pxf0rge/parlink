import 'package:flutter/foundation.dart';
import 'package:parlink/core/network/api_exception.dart';
import 'package:parlink/features/contact_requests/data/contact_request_repository.dart';
import 'package:parlink/features/contact_requests/domain/contact_request.dart';

/// مخزن درخواست‌های ارتباط — از API واقعی.
class ContactRequestStore extends ChangeNotifier {
  ContactRequestStore._();

  static final ContactRequestStore instance = ContactRequestStore._();

  final ContactRequestRepository _repo = ContactRequestRepository();
  final List<ContactRequest> _requests = [];
  bool _loading = false;
  bool _loaded = false;
  String? _error;

  bool get isLoading => _loading;
  bool get hasLoaded => _loaded;
  String? get error => _error;

  List<ContactRequest> get requests {
    final list = List<ContactRequest>.of(_requests);
    list.sort((a, b) => b.id.compareTo(a.id));
    return list;
  }

  ContactRequest? byId(String id) {
    for (final r in _requests) {
      if (r.id == id) return r;
    }
    return null;
  }

  /// سازگاری با صفحات قدیمی — دیگر دادهٔ دمو seed نمی‌شود.
  void ensureSeeded() {
    if (!_loaded && !_loading) {
      refresh();
    }
  }

  void resetDemo() {
    _requests.clear();
    _loaded = false;
    _error = null;
    notifyListeners();
  }

  Future<void> refresh() async {
    if (_loading) return;
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final items = await _repo.fetchMine();
      _requests
        ..clear()
        ..addAll(items);
      _loaded = true;
    } on ApiException catch (e) {
      _error = e.message;
    } on Object {
      _error = 'بارگذاری درخواست‌ها ناموفق بود.';
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<ContactRequest> submitRequest({
    required int representativeId,
    required String representativeName,
    required String district,
    required ContactRequestSubject subject,
    required String description,
    required ContactPriority priority,
    required String city,
    List<ContactAttachment> attachments = const [],
  }) async {
    final request = await _repo.create(
      representativeId: representativeId,
      subject: subject,
      description: description,
      priority: priority,
      city: city,
      district: district,
      attachments: attachments,
    );
    _requests.removeWhere((r) => r.id == request.id);
    _requests.insert(0, request);
    _loaded = true;
    notifyListeners();
    return request;
  }

  Future<ContactRequest?> loadDetail(String id) async {
    try {
      final request = await _repo.fetchById(id);
      final index = _requests.indexWhere((r) => r.id == id);
      if (index >= 0) {
        _requests[index] = request;
      } else {
        _requests.insert(0, request);
      }
      notifyListeners();
      return request;
    } on Object {
      return byId(id);
    }
  }
}
