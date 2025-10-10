import '../../../domain/entities/user_entity.dart';
import '../../models/user_model.dart';

abstract class AuthDataSource {
  Future<UserModel> login(String email, String password);
  Future<void> logout();
  Future<UserModel?> getCurrentUser();
}

class MockAuthDataSource implements AuthDataSource {
  // Simulación de una base de datos de usuarios remota.
  static final List<UserModel> _users = [
    const UserModel(id: 'admin-01', name: 'Dueño de la Constructora', email: 'admin@strop.com', role: UserRole.admin),
    const UserModel(id: 'super-01', name: 'Ing. Superintendente', email: 'super@strop.com', role: UserRole.superintendent),
    const UserModel(id: 'res-01', name: 'Arq. Residente de Obra', email: 'residente@strop.com', role: UserRole.resident),
  ];

  UserModel? _currentUser;

  @override
  Future<UserModel> login(String email, String password) async {
    await Future.delayed(const Duration(seconds: 1)); // Simular llamada de red
  
    // En una app real, aquí validarías el password.
    if (password == '123456') {
      try {
        final user = _users.firstWhere((user) => user.email == email);
        _currentUser = user;
        return user;
      } catch (e) {
        throw Exception('Usuario no encontrado.');
      }
    } else {
      throw Exception('Contraseña incorrecta.');
    }
  }

  @override
  Future<void> logout() async {
    await Future.delayed(const Duration(milliseconds: 500));
    _currentUser = null;
  }

  @override
  Future<UserModel?> getCurrentUser() async {
    await Future.delayed(const Duration(milliseconds: 200));
    return _currentUser;
  }
}