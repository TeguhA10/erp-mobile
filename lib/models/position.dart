import '../utils/type_parser.dart';

class Position {
  final int id;
  final String name;
  final String code;
  final int? parentId;
  final int level;
  final String division;
  final int branchId;
  final List<Position> children;

  Position({
    required this.id,
    required this.name,
    required this.code,
    this.parentId,
    required this.level,
    required this.division,
    required this.branchId,
    this.children = const [],
  });

  factory Position.fromJson(Map<String, dynamic> json) {
    var rawChildren = json['children'] as List?;
    List<Position> childrenList = rawChildren != null
        ? rawChildren.map((e) => Position.fromJson(e as Map<String, dynamic>)).toList()
        : [];

    return Position(
      id: TypeParser.asInt(json['id']),
      name: TypeParser.asString(json['name']),
      code: TypeParser.asString(json['code']),
      parentId: TypeParser.asIntOrNull(json['parentId'] ?? json['parent_position_id']),
      level: TypeParser.asInt(json['level'] ?? 4),
      division: TypeParser.asString(json['division']),
      branchId: TypeParser.asInt(json['branchId'] ?? json['branch_id'] ?? 1),
      children: childrenList,
    );
  }

  Position copyWith({List<Position>? children}) {
    return Position(
      id: id,
      name: name,
      code: code,
      parentId: parentId,
      level: level,
      division: division,
      branchId: branchId,
      children: children ?? this.children,
    );
  }
}
