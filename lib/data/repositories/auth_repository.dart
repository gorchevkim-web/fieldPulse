import '../../core/storage/secure_session_store.dart';
import '../../domain/models/session.dart';
import '../api/fieldpulse_api.dart';

/// Login / logout and "who is logged in".
class AuthRepository {
  AuthRepository({required this.api, required this.store});
  final FieldPulseApi api;
  final SessionStore store;

  Session? _session;
  Session? get session => _session;

  /// Called at app start: restore the session from secure storage (no network needed).
  Future<Session?> restore() async => _session = await store.read();

  Future<Session> login(String email, String password) async {
    final s = await api.login(email, password);
    await store.write(s);
    return _session = s;
  }

  /// Logout clears the token only. Unsynced check-ins stay on the phone
  /// and are sent after the next login (they belong to repId, not to the token).
  Future<void> logout() async {
    _session = null;
    await store.clear();
  }

  /// Used by the API client to add the Authorization header.
  Future<String?> token() async => (_session ?? await store.read())?.token;
}
