/// Monthly incentive progress from GET /incentives/current
class IncentiveProgress {
  const IncentiveProgress({
    required this.month,
    required this.targetCheckIns,
    required this.achievedCheckIns,
    required this.earnedAmount,
    required this.potentialAmount,
    required this.currency,
  });

  final String month; // "2026-12"
  final int targetCheckIns;
  final int achievedCheckIns;
  final num earnedAmount;
  final num potentialAmount;
  final String currency;

  /// 0.0 .. 1.0 for the progress bar.
  double get progress => targetCheckIns == 0
      ? 0
      : (achievedCheckIns / targetCheckIns).clamp(0.0, 1.0).toDouble();

  factory IncentiveProgress.fromJson(Map<String, dynamic> json) =>
      IncentiveProgress(
        month: json['month'] as String,
        targetCheckIns: json['targetCheckIns'] as int,
        achievedCheckIns: json['achievedCheckIns'] as int,
        earnedAmount: json['earnedAmount'] as num,
        potentialAmount: (json['potentialAmount'] ?? 0) as num,
        currency: json['currency'] as String,
      );

  Map<String, dynamic> toJson() => {
    'month': month,
    'targetCheckIns': targetCheckIns,
    'achievedCheckIns': achievedCheckIns,
    'earnedAmount': earnedAmount,
    'potentialAmount': potentialAmount,
    'currency': currency,
  };
}
