class UserProfile {
  final String id;
  final String displayName;
  final Map<String, dynamic>? preferences;

  const UserProfile({required this.id, required this.displayName, this.preferences});

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: (json['id']?.toString()) ?? '',
      displayName: (json['displayName'] as String?) ?? 'Cineasta',
      preferences: json['preferences'] is Map ? Map<String, dynamic>.from(json['preferences'] as Map) : null,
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
    final directProfile = json['profile'] is Map
        ? UserProfile.fromJson(Map<String, dynamic>.from(json['profile'] as Map))
        : (profilesList.isNotEmpty ? profilesList.first : null);
    final resolvedProfile = directProfile ??
        ((json['displayName'] as String?)?.trim().isNotEmpty == true
            ? UserProfile(
                id: (json['id']?.toString()) ?? '',
                displayName: (json['displayName'] as String).trim(),
                preferences: json['preferences'] is Map
                    ? Map<String, dynamic>.from(json['preferences'] as Map)
                    : null,
              )
            : null);

    return AuthUser(
      id: (json['id']?.toString()) ?? '',
      email: (json['email'] as String?) ?? '',
      role: (json['role'] as String?) ?? 'user',
      profile: resolvedProfile,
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
