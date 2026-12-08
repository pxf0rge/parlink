import 'package:parlink/core/network/api_client.dart';
import 'package:parlink/features/auth/data/auth_session_storage.dart';

/// Shared network + session instances to avoid refresh-token rotation races.
abstract final class AppServices {
  static final AuthSessionStorage sessionStorage = AuthSessionStorage();
  static final ApiClient apiClient = ApiClient(storage: sessionStorage);
}
