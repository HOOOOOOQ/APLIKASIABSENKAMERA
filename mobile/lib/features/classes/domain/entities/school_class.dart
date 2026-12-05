/// Entitas kelas sekolah.
class SchoolClass {
  const SchoolClass({
    required this.id,
    required this.name,
    this.level,
    this.major,
  });

  final String id;
  final String name;

  /// Tingkat, mis. "X", "XI", "XII".
  final String? level;

  /// Jurusan, mis. "IPA", "IPS".
  final String? major;
}
