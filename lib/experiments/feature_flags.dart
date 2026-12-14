/// Remote-config entry for one experiment.
class ExperimentConfig {
  const ExperimentConfig({
    required this.key,
    required this.enabled,
    required this.variants,
    required this.weights,
  });

  factory ExperimentConfig.fromJson(String key, Map<String, dynamic> json) => ExperimentConfig(
    key: key,
    enabled: json['enabled'] as bool,
    variants: (json['variants'] as List<dynamic>).cast<String>(),
    weights: (json['weights'] as List<dynamic>).cast<int>(),
  );

  final String key;

  /// Kill switch: when false, everyone sees the first (control) variant and
  /// no exposures are logged.
  final bool enabled;

  final List<String> variants;
  final List<int> weights;
}

/// Feature flags and experiment configs, loaded from `assets/config/flags.json`.
/// The file stands in for a remote-config service.
class FeatureFlags {
  const FeatureFlags({required this.features, required this.experiments});

  factory FeatureFlags.fromJson(Map<String, dynamic> json) {
    final features = (json['features'] as Map<String, dynamic>).cast<String, bool>();
    final experiments = (json['experiments'] as Map<String, dynamic>).map(
      (key, value) => MapEntry(key, ExperimentConfig.fromJson(key, value as Map<String, dynamic>)),
    );
    return FeatureFlags(features: features, experiments: experiments);
  }

  final Map<String, bool> features;
  final Map<String, ExperimentConfig> experiments;

  /// Unknown features are off.
  bool isEnabled(String feature) => features[feature] ?? false;
}
