import '../../domain/entities/user_entity.dart';

class UserModel extends User {
  const UserModel({
    required super.id,
    required super.name,
    required super.email,
    required super.role,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'],
      name: json['name'],
      email: json['email'],
      role: _paraseUserRole(json['role']),
    );
  }

  static UserRole _paraseUserRole(String roleStr) {
    final normalized = roleStr.toLowerCase(); //normaliza a minusculas

    return UserRole.values.firstWhere(
      (role) => role.name == normalized,
      orElse: () => UserRole.resident, // Valor por defecto si no coincide
    );
  }
}
