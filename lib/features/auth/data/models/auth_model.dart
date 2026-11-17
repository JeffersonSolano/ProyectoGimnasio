import '../../domain/entities/auth_entity.dart';

class AuthUserModel extends AuthUser {
  const AuthUserModel({
    super.id,
    required super.nombre,
    required super.apellidos,
    required super.correo,
    required super.rol,
    super.activo,
  });

  factory AuthUserModel.fromJson(Map<String, dynamic> json) {
    return AuthUserModel(
      id: json['id']?.toString() ?? json['_id']?.toString(),
      nombre: json['nombre'] as String? ?? '',
      apellidos: json['apellidos'] as String? ?? '',
      correo: json['correo'] as String? ?? '',
      rol: json['rol'] as String? ?? '',
      activo: json['activo'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nombre': nombre,
      'apellidos': apellidos,
      'correo': correo,
      'rol': rol,
      'activo': activo,
    };
  }
}

class AuthSessionModel extends AuthSession {
  const AuthSessionModel({required super.token, required super.user});

  factory AuthSessionModel.fromJson(Map<String, dynamic> json) {
    final userJson = json['user'];

    return AuthSessionModel(
      token: json['token'] as String? ?? '',
      user: AuthUserModel.fromJson(
        userJson is Map<String, dynamic>
            ? userJson
            : Map<String, dynamic>.from(userJson as Map? ?? {}),
      ),
    );
  }
}
