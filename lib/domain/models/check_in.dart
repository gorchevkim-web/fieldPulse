/// Where a check-in is in its journey to the server. Shown to the rep on each row.
enum SyncStatus {
  /// Saved on the phone, waiting to be sent.
  pending,

  /// Being sent right now.
  syncing,

  /// Server confirmed it. Payroll will see it.
  synced,

  /// Sending failed (no network / server error). Will retry automatically.
  failed,

  /// Server said no (e.g. 422). Will NOT retry; needs a human.
  rejected,
}

/// One store visit. The [id] is also the idempotency key:
/// it is created once on the phone and sent with every retry,
/// so the server can ignore duplicates and payroll never pays twice.
class CheckIn {
  const CheckIn({
    required this.id,
    required this.repId,
    required this.storeId,
    required this.storeName,
    required this.lat,
    required this.lng,
    required this.accuracyM,
    required this.distanceM,
    required this.checkedInAt,
    this.status = SyncStatus.pending,
    this.attempts = 0,
    this.nextAttemptAt,
    this.lastError,
    this.serverId,
    this.syncedAt,
  });

  final String id; // = idempotency key (UUID v4)
  final String repId;
  final String storeId;
  final String storeName;
  final double lat;
  final double lng;
  final double accuracyM;
  final double distanceM;
  final DateTime
  checkedInAt; // UTC, time on the phone when the rep tapped "Check in"
  final SyncStatus status;
  final int attempts;
  final DateTime? nextAttemptAt; // when the next retry is allowed (backoff)
  final String? lastError;
  final String? serverId;
  final DateTime? syncedAt;

  String get idempotencyKey => id;

  /// Body for POST /check-ins
  Map<String, dynamic> toApiJson() => {
    'idempotencyKey': id,
    'storeId': storeId,
    'lat': lat,
    'lng': lng,
    'accuracyM': accuracyM,
    'distanceM': distanceM,
    'checkedInAt': checkedInAt.toUtc().toIso8601String(),
  };

  /// Row for the local SQLite table.
  Map<String, Object?> toRow() => {
    'id': id,
    'rep_id': repId,
    'store_id': storeId,
    'store_name': storeName,
    'lat': lat,
    'lng': lng,
    'accuracy_m': accuracyM,
    'distance_m': distanceM,
    'checked_in_at': checkedInAt.toUtc().millisecondsSinceEpoch,
    'status': status.name,
    'attempts': attempts,
    'next_attempt_at': nextAttemptAt?.toUtc().millisecondsSinceEpoch,
    'last_error': lastError,
    'server_id': serverId,
    'synced_at': syncedAt?.toUtc().millisecondsSinceEpoch,
  };

  factory CheckIn.fromRow(Map<String, Object?> row) {
    DateTime? time(Object? v) => v == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(v as int, isUtc: true);
    return CheckIn(
      id: row['id'] as String,
      repId: row['rep_id'] as String,
      storeId: row['store_id'] as String,
      storeName: row['store_name'] as String,
      lat: (row['lat'] as num).toDouble(),
      lng: (row['lng'] as num).toDouble(),
      accuracyM: (row['accuracy_m'] as num).toDouble(),
      distanceM: (row['distance_m'] as num).toDouble(),
      checkedInAt: time(row['checked_in_at'])!,
      status: SyncStatus.values.byName(row['status'] as String),
      attempts: row['attempts'] as int,
      nextAttemptAt: time(row['next_attempt_at']),
      lastError: row['last_error'] as String?,
      serverId: row['server_id'] as String?,
      syncedAt: time(row['synced_at']),
    );
  }
}
