class MockDistrictRepresentative {
  const MockDistrictRepresentative({
    required this.id,
    required this.fullName,
    required this.education,
    required this.commission,
    required this.photoUrl,
    this.age,
    this.otherRoles,
  });

  final String id;
  final String fullName;
  final String education;
  final String commission;
  final String photoUrl;
  final int? age;
  final String? otherRoles;

  String get subtitle => '$education / عضو $commission';
}
