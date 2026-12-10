class UserProfile {
  final String id;
  final String displayName;

  const UserProfile({required this.id, required this.displayName});

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: (json['id']?.toString()) ?? '',
      displayName: (json['displayName'] as String?) ?? 'Cineasta',
    );
  }
}

class AuthUser {
  final String id;
  final String email;
  final String role;
  final UserProfile? profile;
  final List<UserProfile> profiles;

  const AuthUser({
    required this.id,
    required this.email,
    this.role = 'user',
    this.profile,
    this.profiles = const [],
  });

  bool get isAdmin => role == 'admin';
  bool get isEmployee => role == 'employee';
  bool get isStaff => isAdmin || isEmployee;

  String get roleLabel => switch (role) {
        'admin' => 'ADMINISTRADOR',
        'employee' => 'EMPLEADO',
        _ => 'CLIENTE',
      };

  String get displayName =>
      profile?.displayName ??
      (profiles.isNotEmpty ? profiles.first.displayName : 'cineasta');

  String get initial =>
      displayName.isNotEmpty ? displayName[0].toUpperCase() : 'C';

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    final profilesList = (json['profiles'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => UserProfile.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    UserProfile? directProfile;
    if (json['profile'] is Map) {
      directProfile = UserProfile.fromJson(
        Map<String, dynamic>.from(json['profile'] as Map),
      );
    } else if (json['displayName'] is String &&
        (json['displayName'] as String).trim().isNotEmpty) {
      directProfile = UserProfile(
        id: (json['id']?.toString()) ?? '',
        displayName: (json['displayName'] as String).trim(),
      );
    } else if (profilesList.isNotEmpty) {
      directProfile = profilesList.first;
    }

    return AuthUser(
      id: (json['id']?.toString()) ?? '',
      email: (json['email'] as String?) ?? '',
      role: (json['role'] as String?) ?? 'user',
      profile: directProfile,
      profiles: profilesList,
    );
  }
}

class AuthResult {
  final String token;
  final AuthUser user;

  const AuthResult({required this.token, required this.user});

  factory AuthResult.fromJson(Map<String, dynamic> json) {
    return AuthResult(
      token: (json['token'] as String?) ?? '',
      user: AuthUser.fromJson(
        Map<String, dynamic>.from(json['user'] as Map? ?? const {}),
      ),
    );
  }
}
