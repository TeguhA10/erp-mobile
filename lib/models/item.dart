import '../utils/type_parser.dart';

class Item {
  final int id;
  final String name;
  final String sku;
  final String category;
  final String unit;
  final String description;
  final bool active;
  final int defaultVendorId;
  final String defaultVendorName;
  final double lastPrice;

  Item({
    required this.id,
    required this.name,
    required this.sku,
    required this.category,
    required this.unit,
    required this.description,
    required this.active,
    required this.defaultVendorId,
    required this.defaultVendorName,
    required this.lastPrice,
  });

  factory Item.fromJson(Map<String, dynamic> json) {
    return Item(
      id: TypeParser.asInt(json['id']),
      name: TypeParser.asString(json['name']),
      sku: TypeParser.asString(json['sku'] ?? json['code']),
      category: TypeParser.asString(json['category'] ?? 'General'),
      unit: TypeParser.asString(json['unit'] ?? 'pcs'),
      description: TypeParser.asString(json['description']),
      active: TypeParser.asBool(json['active'] ?? json['is_active']),
      defaultVendorId: TypeParser.asInt(json['defaultVendorId'] ?? json['default_vendor_id']),
      defaultVendorName: TypeParser.asString(json['defaultVendorName'] ?? json['default_vendor_name']),
      lastPrice: TypeParser.asDouble(json['lastPrice'] ?? json['last_price']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'sku': sku,
      'name': name,
      'description': description,
      'category': category,
      'unit': unit,
      'defaultVendorId': defaultVendorId,
      'lastPrice': lastPrice,
      'active': active,
    };
  }
}
