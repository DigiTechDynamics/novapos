import '../../features/auth/providers/auth_provider.dart';

class AppUser {
  final int? id;
  final String name;
  final String pinHash;
  final UserRole role;
  final bool isActive;
  final DateTime? createdAt;

  AppUser({
    this.id,
    required this.name,
    required this.pinHash,
    required this.role,
    this.isActive = true,
    this.createdAt,
  });

  factory AppUser.fromMap(Map<String, dynamic> map) {
    return AppUser(
      id: map['id'],
      name: map['name'],
      pinHash: map['pin_hash'],
      role: UserRole.values.firstWhere(
        (e) => e.name == map['role'],
        orElse: () => UserRole.none,
      ),
      isActive: map['is_active'] == 1,
      createdAt: map['created_at'] != null 
          ? DateTime.parse(map['created_at']) 
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'pin_hash': pinHash,
      'role': role.name,
      'is_active': isActive ? 1 : 0,
      if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
    };
  }
}
