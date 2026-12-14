import 'dart:convert';

import 'package:crypto/crypto.dart';

import 'feature_flags.dart';

/// The variant a user sees in one experiment.
class Assignment {
  const Assignment({
    required this.userId,
    required this.experimentKey,
    required this.variant,
    required this.isActive,
  });

  final String userId;
  final String experimentKey;
  final String variant;

  /// False when the experiment is switched off or missing from config. The
  /// user then sees the control variant and is not counted in the experiment.
  final bool isActive;
}

/// Deterministic, stateless variant assignment.
///
/// The bucket comes from SHA-256 of `experimentKey:userId`, so the same user
/// always gets the same variant on every device and app start without storing
/// anything, and assignments in different experiments are independent.
class ExperimentService {
  const ExperimentService();

  String assign(String userId, String experimentKey, List<String> variants, List<int> weights) {
    if (variants.isEmpty || variants.length != weights.length) {
      throw ArgumentError('variants and weights must be non-empty and the same length');
    }
    if (weights.any((w) => w < 0)) {
      throw ArgumentError.value(weights, 'weights', 'must not be negative');
    }
    final total = weights.fold<int>(0, (sum, w) => sum + w);
    if (total == 0) throw ArgumentError.value(weights, 'weights', 'must not all be zero');

    final bucket = _hash32('$experimentKey:$userId') % total;
    var upperBound = 0;
    for (var i = 0; i < variants.length; i++) {
      upperBound += weights[i];
      if (bucket < upperBound) return variants[i];
    }
    throw StateError('unreachable: bucket $bucket outside total $total');
  }

  Assignment assignmentFor(String userId, ExperimentConfig config) => Assignment(
    userId: userId,
    experimentKey: config.key,
    variant: config.enabled
        ? assign(userId, config.key, config.variants, config.weights)
        : config.variants.first,
    isActive: config.enabled,
  );

  /// First 4 bytes of the digest as an unsigned 32-bit int. Built with
  /// multiplication rather than bit shifts, which go negative on web (JS).
  static int _hash32(String input) {
    final bytes = sha256.convert(utf8.encode(input)).bytes;
    return ((bytes[0] * 256 + bytes[1]) * 256 + bytes[2]) * 256 + bytes[3];
  }
}
