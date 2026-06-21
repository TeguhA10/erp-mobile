import '../utils/type_parser.dart';

class Branch {
  final int id;
  final String name;
  final String code;
  final int? parentId;
  final String address;
  final bool isActive;
  final List<Branch> children;

  Branch({
    required this.id,
    required this.name,
    required this.code,
    this.parentId,
    required this.address,
    required this.isActive,
    this.children = const [],
  });

  factory Branch.fromJson(Map<String, dynamic> json) {
    var rawChildren = json['children'] as List?;
    List<Branch> childrenList = rawChildren != null
        ? rawChildren.map((e) => Branch.fromJson(e as Map<String, dynamic>)).toList()
        : [];

    return Branch(
      id: TypeParser.asInt(json['id']),
      name: TypeParser.asString(json['name']),
      code: TypeParser.asString(json['code']),
      parentId: TypeParser.asIntOrNull(json['parentId'] ?? json['parent_id']),
      address: TypeParser.asString(json['address']),
      isActive: TypeParser.asBool(json['isActive'] ?? json['is_active']),
      children: childrenList,
    );
  }

  Branch copyWith({List<Branch>? children}) {
    return Branch(
      id: id,
      name: name,
      code: code,
      parentId: parentId,
      address: address,
      isActive: isActive,
      children: children ?? this.children,
    );
  }
}
