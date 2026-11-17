class AppUser {
  final int id;
  final String username;
  final String fullName;
  final String? email;
  final String? mobile;
  final String role;

  AppUser({
    required this.id,
    required this.username,
    required this.fullName,
    this.email,
    this.mobile,
    this.role = 'operator',
  });

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id'].toString()) ?? 0,
      username: json['username'] ?? '',
      fullName: json['full_name'] ?? json['username'] ?? '',
      email: json['email'],
      mobile: json['mobile'],
      role: json['role'] ?? 'operator',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'username': username,
    'full_name': fullName,
    'email': email,
    'mobile': mobile,
    'role': role,
  };
}
