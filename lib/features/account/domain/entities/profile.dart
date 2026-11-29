class Profile {
  final String name;
  final String email;
  final String phone;

  /// Tanggal lahir opsional.
  final DateTime? birthDate;
  final String domicile;

  const Profile({
    required this.name,
    required this.email,
    required this.phone,
    this.birthDate,
    this.domicile = '',
  });

  String get displayName => name.trim().isEmpty ? email : name;

  Profile copyWith({
    String? name,
    String? email,
    String? phone,
    DateTime? birthDate,
    String? domicile,
  }) {
    return Profile(
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      birthDate: birthDate ?? this.birthDate,
      domicile: domicile ?? this.domicile,
    );
  }
}
