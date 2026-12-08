/// Remote config from GET /app-config.
/// Used for (1) forced update and (2) feature flags / kill switches.
class AppConfig {
  const AppConfig({
    required this.minSupportedVersion,
    required this.latestVersion,
    required this.storeUrlAndroid,
    required this.storeUrlIos,
    required this.featureFlags,
  });

  final String minSupportedVersion;
  final String latestVersion;
  final String storeUrlAndroid;
  final String storeUrlIos;
  final Map<String, bool> featureFlags;

  /// Names of the flags the app understands.
  static const flagIncentives = 'incentives';
  static const flagTodayVisits = 'todayVisits';

  /// Safe default used before the first successful download:
  /// never blocks the rep, everything on.
  static const fallback = AppConfig(
    minSupportedVersion: '0.0.0',
    latestVersion: '0.0.0',
    storeUrlAndroid: '',
    storeUrlIos: '',
    featureFlags: {},
  );

  /// A missing flag counts as ON, so a typo in the backend cannot hide a feature by accident.
  bool isEnabled(String flag) => featureFlags[flag] ?? true;

  factory AppConfig.fromJson(Map<String, dynamic> json) {
    // Missing fields are allowed (old backend / partial config): use empty maps.
    final urls = Map<String, dynamic>.from((json['storeUrl'] ?? {}) as Map);
    final flags = Map<String, dynamic>.from(
      (json['featureFlags'] ?? {}) as Map,
    );
    return AppConfig(
      minSupportedVersion: json['minSupportedVersion'] as String,
      latestVersion:
          (json['latestVersion'] ?? json['minSupportedVersion']) as String,
      storeUrlAndroid: (urls['android'] ?? '') as String,
      storeUrlIos: (urls['ios'] ?? '') as String,
      featureFlags: flags.map((k, v) => MapEntry(k, v == true)),
    );
  }

  Map<String, dynamic> toJson() => {
    'minSupportedVersion': minSupportedVersion,
    'latestVersion': latestVersion,
    'storeUrl': {'android': storeUrlAndroid, 'ios': storeUrlIos},
    'featureFlags': featureFlags,
  };
}
