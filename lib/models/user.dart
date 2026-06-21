import '../utils/type_parser.dart';

class User {
  final int id;
  final String name;
  final String email;
  final String roleId;
  final int? branchId;
  final bool active;

  User({
    required this.id,
    required this.name,
    required this.email,
    required this.roleId,
    this.branchId,
    required this.active,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    dynamic rawRole = json['roleId'] ?? json['role'] ?? '';
    String roleStr = '';
    if (rawRole is Map) {
      roleStr = TypeParser.asString(rawRole['id'] ?? rawRole['name'] ?? '');
    } else {
      roleStr = TypeParser.asString(rawRole);
    }

    return User(
      id: TypeParser.asInt(json['id']),
      name: TypeParser.asString(json['name']),
      email: TypeParser.asString(json['email']),
      roleId: roleStr,
      branchId: TypeParser.asIntOrNull(json['branchId'] ?? json['branch_id']),
      active: TypeParser.asBool(json['active'] ?? json['is_active']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'roleId': roleId,
      'branchId': branchId,
      'active': active,
    };
  }

  // Role verification helpers
  bool get isSuperadmin => roleId == 'superadmin';
  bool get isAdminHrd => roleId == 'admin_hrd';
  bool get isAdminPurchasing => roleId == 'admin_purchasing';
  bool get isBranchAdmin => roleId == 'admin_cabang';
  bool get isBranchStaff => roleId == 'staff_purchasing';
}
