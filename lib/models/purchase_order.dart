import '../utils/type_parser.dart';

class PurchaseOrder {
  final int id;
  final String poNumber;
  final int branchId;
  final String branchName;
  final int vendorId;
  final String vendorName;
  final double totalAmount;
  final String status;
  final int creatorId;
  final String creatorName;
  final String createdAt;
  final List<PurchaseOrderItem> items;
  final List<PurchaseOrderTimelineEvent> timeline;
  final Map<String, dynamic>? vendorDetails;
  final Map<String, dynamic>? branchDetails;
  final Map<String, dynamic>? creatorDetails;
  final String tanggalPengiriman;
  final String catatan;

  PurchaseOrder({
    required this.id,
    required this.poNumber,
    required this.branchId,
    required this.branchName,
    required this.vendorId,
    required this.vendorName,
    required this.totalAmount,
    required this.status,
    required this.creatorId,
    required this.creatorName,
    required this.createdAt,
    required this.items,
    required this.timeline,
    this.vendorDetails,
    this.branchDetails,
    this.creatorDetails,
    required this.tanggalPengiriman,
    required this.catatan,
  });

  factory PurchaseOrder.fromJson(Map<String, dynamic> json) {
    var rawItems = json['items'] as List?;
    List<PurchaseOrderItem> itemsList = rawItems != null
        ? rawItems.map((e) => PurchaseOrderItem.fromJson(e as Map<String, dynamic>)).toList()
        : [];

    var rawTimeline = json['timeline'] as List?;
    List<PurchaseOrderTimelineEvent> timelineList = rawTimeline != null
        ? rawTimeline.map((e) => PurchaseOrderTimelineEvent.fromJson(e as Map<String, dynamic>)).toList()
        : [];

    return PurchaseOrder(
      id: TypeParser.asInt(json['id']),
      poNumber: TypeParser.asString(json['poNumber'] ?? json['po_number']),
      branchId: TypeParser.asInt(json['branchId'] ?? json['branch_id']),
      branchName: TypeParser.asString(json['branchName'] ?? json['branch_name']),
      vendorId: TypeParser.asInt(json['vendorId'] ?? json['vendor_id']),
      vendorName: TypeParser.asString(json['vendorName'] ?? json['vendor_name']),
      totalAmount: TypeParser.asDouble(json['totalAmount'] ?? json['total_amount']),
      status: TypeParser.asString(json['status']),
      creatorId: TypeParser.asInt(json['creatorId'] ?? json['requested_by']),
      creatorName: TypeParser.asString(json['creatorName'] ?? json['requested_by_name']),
      createdAt: TypeParser.asString(json['createdAt'] ?? json['created_at'] ?? json['tanggal_po']),
      items: itemsList,
      timeline: timelineList,
      vendorDetails: json['vendorDetails'] ?? json['vendor'],
      branchDetails: json['branchDetails'] ?? json['branch'],
      creatorDetails: json['creatorDetails'],
      tanggalPengiriman: TypeParser.asString(json['tanggalPengiriman'] ?? json['tanggal_pengiriman'] ?? json['delivery_date']),
      catatan: TypeParser.asString(json['catatan'] ?? json['notes'] ?? json['description']),
    );
  }
}

class PurchaseOrderItem {
  final int id;
  final int itemId;
  final double qty;
  final double price;
  final double subtotal;
  final String itemName;
  final String itemSku;
  final String itemCategory;

  PurchaseOrderItem({
    required this.id,
    required this.itemId,
    required this.qty,
    required this.price,
    required this.subtotal,
    required this.itemName,
    required this.itemSku,
    required this.itemCategory,
  });

  factory PurchaseOrderItem.fromJson(Map<String, dynamic> json) {
    return PurchaseOrderItem(
      id: TypeParser.asInt(json['id']),
      itemId: TypeParser.asInt(json['itemId'] ?? json['item_id']),
      qty: TypeParser.asDouble(json['qty'] ?? json['quantity']),
      price: TypeParser.asDouble(json['price'] ?? json['unit_price']),
      subtotal: TypeParser.asDouble(json['subtotal'] ?? json['sub_total']),
      itemName: TypeParser.asString(json['itemName'] ?? json['item_name']),
      itemSku: TypeParser.asString(json['itemSku'] ?? json['item_code']),
      itemCategory: TypeParser.asString(json['itemCategory'] ?? json['item_category']),
    );
  }
}

class PurchaseOrderTimelineEvent {
  final String status;
  final String timestamp;
  final String note;

  PurchaseOrderTimelineEvent({
    required this.status,
    required this.timestamp,
    required this.note,
  });

  factory PurchaseOrderTimelineEvent.fromJson(Map<String, dynamic> json) {
    return PurchaseOrderTimelineEvent(
      status: TypeParser.asString(json['status'] ?? json['action']),
      timestamp: TypeParser.asString(json['timestamp'] ?? json['created_at'] ?? json['tanggal_log']),
      note: TypeParser.asString(json['note'] ?? json['notes'] ?? json['description'] ?? json['alasan'] ?? ''),
    );
  }
}
