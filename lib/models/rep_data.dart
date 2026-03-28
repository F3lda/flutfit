class RepData {
  final int repNumber;
  final DateTime timestamp;
  final Duration durationFromPrevious;
  final double peakAcceleration;

  const RepData({
    required this.repNumber,
    required this.timestamp,
    required this.durationFromPrevious,
    required this.peakAcceleration,
  });

  Map<String, dynamic> toMap() => {
        'repNumber': repNumber,
        'timestamp': timestamp.millisecondsSinceEpoch,
        'durationFromPreviousMs': durationFromPrevious.inMilliseconds,
        'peakAcceleration': peakAcceleration,
      };

  factory RepData.fromMap(Map<String, dynamic> map) => RepData(
        repNumber: map['repNumber'] as int,
        timestamp:
            DateTime.fromMillisecondsSinceEpoch(map['timestamp'] as int),
        durationFromPrevious:
            Duration(milliseconds: map['durationFromPreviousMs'] as int),
        peakAcceleration: (map['peakAcceleration'] as num).toDouble(),
      );

  /// Pace classification relative to average duration.
  RepPace paceRelativeTo(Duration averageDuration) {
    final ratio =
        durationFromPrevious.inMilliseconds / averageDuration.inMilliseconds;
    if (ratio <= 1.15) return RepPace.consistent;
    if (ratio <= 1.40) return RepPace.slowing;
    return RepPace.significantlySlower;
  }
}

enum RepPace { consistent, slowing, significantlySlower }
