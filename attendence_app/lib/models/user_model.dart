class UserModel {
  final int? id;
  final String email;
  final String password;
  final String role;

  UserModel({
    this.id,
    required this.email,
    required this.password,
    required this.role,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'email': email,
        'password': password,
        'role': role,
      };

  factory UserModel.fromMap(Map<String, dynamic> map) => UserModel(
        id: map['id'],
        email: map['email'],
        password: map['password'],
        role: map['role'],
      );
}
