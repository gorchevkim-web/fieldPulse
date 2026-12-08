/// Build-time environment. Values come from `--dart-define-from-file=config/<flavor>.json`
/// so each flavour (dev / staging / prod) has its own API URL and settings without code edits.
enum Flavor { dev, staging, prod }

class Env {
  const Env({
    required this.flavor,
    required this.apiBaseUrl,
    required this.sentryDsn,
    required this.certPins,
    required this.allowLocationOverride,
  });

  final Flavor flavor;
  final String apiBaseUrl;
  final String sentryDsn;

  /// SHA-256 fingerprints (hex) of the API server certificate. Empty = pinning off.
  final List<String> certPins;

  /// Dev/staging only: lets a tester simulate "at the store" / "far away" during a demo.
  final bool allowLocationOverride;

  bool get isProd => flavor == Flavor.prod;

  static Env fromDefines() {
    const flavorName = String.fromEnvironment('FLAVOR', defaultValue: 'dev');
    final flavor = Flavor.values.firstWhere(
      (f) => f.name == flavorName,
      orElse: () => Flavor.dev,
    );
    const pins = String.fromEnvironment('CERT_PINS');
    return Env(
      flavor: flavor,
      apiBaseUrl: const String.fromEnvironment(
        'API_BASE_URL',
        defaultValue: 'http://localhost:4010',
      ),
      sentryDsn: const String.fromEnvironment('SENTRY_DSN'),
      certPins: pins.isEmpty
          ? const []
          : pins.split(',').map((p) => p.trim().toLowerCase()).toList(),
      allowLocationOverride: flavor != Flavor.prod,
    );
  }
}
