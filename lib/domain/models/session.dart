/// The logged-in rep. Saved in secure storage (see SecureSessionStore).
class Session {
  const Session({
    required this.token,
    required this.expiresAt,
    required this.repId,
    required this.repName,
  });

  final String token;
  final DateTime expiresAt;
  final String repId;
  final String repName;

  bool get isExpired => DateTime.now().toUtc().isAfter(expiresAt);

  /// Builds a session from the /auth/login response.
  factory Session.fromLoginJson(Map<String, dynamic> json) {
    final rep = json['rep'] as Map<String, dynamic>;
    return Session(
      token: json['accessToken'] as String,
      expiresAt: DateTime.parse(json['expiresAt'] as String).toUtc(),
      repId: rep['id'] as String,
      repName: rep['name'] as String,
    );
  }

  factory Session.fromJson(Map<String, dynamic> json) => Session(
    token: json['token'] as String,
    expiresAt: DateTime.parse(json['expiresAt'] as String),
    repId: json['repId'] as String,
    repName: json['repName'] as String,
  );

  Map<String, dynamic> toJson() => {
    'token': token,
    'expiresAt': expiresAt.toIso8601String(),
    'repId': repId,
    'repName': repName,
  };
}
