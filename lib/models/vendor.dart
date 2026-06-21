import '../utils/type_parser.dart';

class Vendor {
  final int id;
  final String name;
  final String code;
  final String contact;
  final String email;
  final String address;
  final String npwp;
  final int paymentTermDays;
  final bool active;
  final List<VendorPurchaseHistoryItem> poHistory;

  Vendor({
    required this.id,
    required this.name,
    required this.code,
    required this.contact,
    required this.email,
    required this.address,
    required this.npwp,
    required this.paymentTermDays,
    required this.active,
    this.poHistory = const [],
  });

  factory Vendor.fromJson(Map<String, dynamic> json) {
    var rawHistory = json['poHistory'] as List?;
    List<VendorPurchaseHistoryItem> historyList = rawHistory != null
        ? rawHistory.map((e) => VendorPurchaseHistoryItem.fromJson(e as Map<String, dynamic>)).toList()
        : [];

    return Vendor(
      id: TypeParser.asInt(json['id']),
      name: TypeParser.asString(json['name']),
      code: TypeParser.asString(json['code']),
      contact: TypeParser.asString(json['contact'] ?? json['contact_person']),
      email: TypeParser.asString(json['email']),
      address: TypeParser.asString(json['address']),
      npwp: TypeParser.asString(json['npwp']),
      paymentTermDays: TypeParser.asInt(json['paymentTermDays'] ?? json['payment_term_days'] ?? 30),
      active: TypeParser.asBool(json['active'] ?? json['is_active']),
      poHistory: historyList,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'code': code,
      'contact': contact,
      'email': email,
      'address': address,
      'npwp': npwp,
      'paymentTermDays': paymentTermDays,
      'active': active,
    };
  }
}

class VendorPurchaseHistoryItem {
  final int id;
  final String poNumber;
  final String createdAt;
  final double totalAmount;
  final String status;
  final String branchName;

  VendorPurchaseHistoryItem({
    required this.id,
    required this.poNumber,
    required this.createdAt,
    required this.totalAmount,
    required this.status,
    required this.branchName,
  });

  factory VendorPurchaseHistoryItem.fromJson(Map<String, dynamic> json) {
    return VendorPurchaseHistoryItem(
      id: TypeParser.asInt(json['id']),
      poNumber: TypeParser.asString(json['poNumber'] ?? json['po_number']),
      createdAt: TypeParser.asString(json['createdAt'] ?? json['created_at'] ?? json['tanggal_po']),
      totalAmount: TypeParser.asDouble(json['totalAmount'] ?? json['total_amount']),
      status: TypeParser.asString(json['status']),
      branchName: TypeParser.asString(json['branchName'] ?? json['branch_name']),
    );
  }
}
