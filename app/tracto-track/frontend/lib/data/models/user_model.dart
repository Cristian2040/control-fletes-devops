class UserModel {
  final String id;
  final String username;
  final String email;
  final String nombre;
  final String role; // 'admin' (Dueño de flotilla) | 'chofer' (Chofer de la empresa)
  final String roleLabel;
  final String empresa;

  const UserModel({
    required this.id,
    required this.username,
    required this.email,
    required this.nombre,
    required this.role,
    required this.roleLabel,
    required this.empresa,
  });

  bool get isAdmin => role == 'admin';
  bool get isChofer => role == 'chofer';

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final roleValue = (json['role'] ?? 'chofer').toString();
    return UserModel(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      username: (json['username'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      nombre: (json['nombre'] ?? '').toString(),
      role: roleValue,
      roleLabel: (json['roleLabel'] ??
              (roleValue == 'admin'
                  ? 'Dueño de Flotilla'
                  : 'Chofer de Unidad'))
          .toString(),
      empresa: (json['empresa'] ?? 'Tracto Track Logistics').toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'email': email,
      'nombre': nombre,
      'role': role,
      'roleLabel': roleLabel,
      'empresa': empresa,
    };
  }
}
