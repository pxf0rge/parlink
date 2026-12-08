import 'package:parlink/features/home/presentation/models/home_models.dart';

/// In-memory cache for home feed JSON prefetched during splash.
abstract final class HomeCache {
  static HomePayload? _payload;

  static HomePayload? take() {
    final cached = _payload;
    _payload = null;
    return cached;
  }

  static HomePayload? peek() => _payload;

  static void save(HomePayload payload) {
    _payload = payload;
  }

  static void clear() {
    _payload = null;
  }
}
