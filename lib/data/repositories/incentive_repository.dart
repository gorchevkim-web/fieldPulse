import '../../domain/models/incentive.dart';
import '../api/fieldpulse_api.dart';
import '../db/cache_store.dart';

class IncentiveResult {
  const IncentiveResult(this.progress, {required this.fromCache});
  final IncentiveProgress progress;
  final bool fromCache;
}

/// Monthly incentive progress. Offline = last saved value (marked "offline" in the UI).
class IncentiveRepository {
  IncentiveRepository({required this.api, required this.cache});
  final FieldPulseApi api;
  final CacheStore cache;

  static const _cacheKey = 'incentives.v1';

  Future<IncentiveResult> current() async {
    try {
      final p = await api.incentives();
      await cache.putJson(_cacheKey, p.toJson());
      return IncentiveResult(p, fromCache: false);
    } on ApiException catch (e) {
      if (e.kind == ApiErrorKind.unauthorized) rethrow;
      final saved = await cache.getJson(_cacheKey);
      if (saved == null) rethrow;
      return IncentiveResult(
        IncentiveProgress.fromJson(saved as Map<String, dynamic>),
        fromCache: true,
      );
    }
  }
}
