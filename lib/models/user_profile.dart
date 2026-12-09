import 'package:cloud_firestore/cloud_firestore.dart';

/// Student profile stored in Firestore at users/{uid}.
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

  factory UserProfile.fromMap(String uid, Map<String, dynamic> map) =>
      UserProfile(
        uid: uid,
        name: map['name'] as String? ?? '',
        email: map['email'] as String? ?? '',
        nim: map['nim'] as String? ?? '',
        studyProgram: map['studyProgram'] as String? ?? '',
        semester: (map['semester'] as num?)?.toInt() ?? 1,
      );

  Map<String, dynamic> toMap() => {
        'name': name,
        'email': email,
        'nim': nim,
        'studyProgram': studyProgram,
        'semester': semester,
        'updatedAt': FieldValue.serverTimestamp(),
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
