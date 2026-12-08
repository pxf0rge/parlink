class CivicTopic {
  const CivicTopic({required this.key, required this.label});

  final String key;
  final String label;

  factory CivicTopic.fromJson(Map<String, dynamic> j) => CivicTopic(
        key: (j['key'] ?? '').toString(),
        label: (j['label'] ?? '').toString(),
      );
}

class ProfileInterests {
  const ProfileInterests({
    this.cityId,
    this.cityName,
    this.provinceId,
    this.province,
    this.electoralDistrict,
    this.topics = const [],
    this.availableTopics = const [],
  });

  final int? cityId;
  final String? cityName;
  final int? provinceId;
  final String? province;
  final String? electoralDistrict;
  final List<String> topics;
  final List<CivicTopic> availableTopics;

  factory ProfileInterests.fromJson(Map<String, dynamic> j) {
    final available = (j['availableTopics'] as List<dynamic>? ?? const [])
        .whereType<Map>()
        .map((e) => CivicTopic.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    final topics = (j['topics'] as List<dynamic>? ?? const [])
        .map((e) => e.toString())
        .where((e) => e.isNotEmpty)
        .toList();
    return ProfileInterests(
      cityId: (j['cityId'] as num?)?.toInt(),
      cityName: j['cityName']?.toString(),
      provinceId: (j['provinceId'] as num?)?.toInt(),
      province: j['province']?.toString(),
      electoralDistrict: j['electoralDistrict']?.toString(),
      topics: topics,
      availableTopics: available,
    );
  }
}
