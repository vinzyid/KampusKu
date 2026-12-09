/// Student profile from GET /api/auth/me.
class UserProfile {
  const UserProfile({
    required this.uid,
    required this.name,
    required this.email,
    this.nim = '',
    this.studyProgram = '',
    this.semester = 1,
  });

  final String uid;
  final String name;
  final String email;
  final String nim;
  final String studyProgram;
  final int semester;

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
        uid: '${json['id'] ?? ''}',
        name: json['name'] as String? ?? '',
        email: json['email'] as String? ?? '',
        nim: json['nim'] as String? ?? '',
        studyProgram: json['study_program'] as String? ?? '',
        semester: (json['semester'] as num?)?.toInt() ?? 1,
      );

  Map<String, dynamic> toJson() => {
        'id': uid,
        'name': name,
        'email': email,
        'nim': nim,
        'study_program': studyProgram,
        'semester': semester,
      };

  UserProfile copyWith({
    String? name,
    String? nim,
    String? studyProgram,
    int? semester,
  }) =>
      UserProfile(
        uid: uid,
        email: email,
        name: name ?? this.name,
        nim: nim ?? this.nim,
        studyProgram: studyProgram ?? this.studyProgram,
        semester: semester ?? this.semester,
      );
}
