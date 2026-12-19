import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a persisted order document (`ORD-XXXX`) in Firestore `orders`.
class OrderModel {
  final String orderId;
  final String userId;
  final String customerName;
  final String customerEmail;
  final String customerPhone;
  final String role;
  final List<Map<String, dynamic>> items;
  final double subtotal;
  final double gstAmount;
  final double bonusDiscount;
  final double totalAmount;
  final String status; // Placed -> Dispatched -> Delivered
  final String paymentId;
  final String deliveryAddress;
  final double latitude;
  final double longitude;
  final Map<String, dynamic> webhookLog;
  final DateTime createdAt;

  const OrderModel({
    required this.orderId,
    required this.userId,
    required this.customerName,
    required this.customerEmail,
    required this.customerPhone,
    required this.role,
    required this.items,
    required this.subtotal,
    required this.gstAmount,
    required this.bonusDiscount,
    required this.totalAmount,
    required this.status,
    required this.paymentId,
    required this.deliveryAddress,
    required this.latitude,
    required this.longitude,
    required this.webhookLog,
    required this.createdAt,
  });

  int get statusStepIndex {
    switch (status.toLowerCase()) {
      case 'delivered':
        return 2;
      case 'dispatched':
        return 1;
      default:
        return 0;
    }
  }

  factory OrderModel.fromMap(Map<String, dynamic> map, {String? docId}) {
    final ts = map['createdAt'];
    DateTime created;
    if (ts is Timestamp) {
      created = ts.toDate();
    } else if (ts is String) {
      created = DateTime.tryParse(ts) ?? DateTime.now();
    } else {
      created = DateTime.now();
    }

    final rawItems = (map['items'] as List<dynamic>?) ?? const [];

    return OrderModel(
      orderId: (map['orderId'] as String?) ?? docId ?? 'ORD-0000',
      userId: (map['userId'] as String?) ?? '',
      customerName: (map['customerName'] as String?) ?? '',
      customerEmail: (map['customerEmail'] as String?) ?? '',
      customerPhone: (map['customerPhone'] as String?) ?? '',
      role: (map['role'] as String?) ?? 'customer',
      items: rawItems
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList(growable: false),
      subtotal: ((map['subtotal'] as num?) ?? 0).toDouble(),
      gstAmount: ((map['gstAmount'] as num?) ?? 0).toDouble(),
      bonusDiscount: ((map['bonusDiscount'] as num?) ?? 0).toDouble(),
      totalAmount: ((map['totalAmount'] as num?) ?? 0).toDouble(),
      status: (map['status'] as String?) ?? 'Placed',
      paymentId: (map['paymentId'] as String?) ?? '',
      deliveryAddress: (map['deliveryAddress'] as String?) ?? '',
      latitude: ((map['latitude'] as num?) ?? 0).toDouble(),
      longitude: ((map['longitude'] as num?) ?? 0).toDouble(),
      webhookLog: map['webhookLog'] is Map
          ? Map<String, dynamic>.from(map['webhookLog'] as Map)
          : const {},
      createdAt: created,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'orderId': orderId,
      'userId': userId,
      'customerName': customerName,
      'customerEmail': customerEmail,
      'customerPhone': customerPhone,
      'role': role,
      'items': items,
      'subtotal': subtotal,
      'gstAmount': gstAmount,
      'bonusDiscount': bonusDiscount,
      'totalAmount': totalAmount,
      'status': status,
      'paymentId': paymentId,
      'deliveryAddress': deliveryAddress,
      'latitude': latitude,
      'longitude': longitude,
      'webhookLog': webhookLog,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
