import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a service or installation ticket stored in `service_bookings`.
class ServiceBooking {
  final String id;
  final String userId;
  final String customerName;
  final String phone;
  final String productName;
  final String issueType;
  final String preferredDate;
  final String address;
  final String notes;
  final String status;
  final DateTime createdAt;

  const ServiceBooking({
    required this.id,
    required this.userId,
    required this.customerName,
    required this.phone,
    required this.productName,
    required this.issueType,
    required this.preferredDate,
    required this.address,
    required this.notes,
    required this.status,
    required this.createdAt,
  });

  factory ServiceBooking.fromMap(Map<String, dynamic> map, {String? docId}) {
    final ts = map['createdAt'];
    DateTime created;
    if (ts is Timestamp) {
      created = ts.toDate();
    } else if (ts is String) {
      created = DateTime.tryParse(ts) ?? DateTime.now();
    } else {
      created = DateTime.now();
    }

    return ServiceBooking(
      id: (map['bookingId'] as String?) ?? docId ?? '',
      userId: (map['userId'] as String?) ?? '',
      customerName: (map['customerName'] as String?) ?? '',
      phone: (map['phone'] as String?) ?? '',
      productName: (map['productName'] as String?) ?? '',
      issueType: (map['issueType'] as String?) ?? 'General Service',
      preferredDate: (map['preferredDate'] as String?) ?? '',
      address: (map['address'] as String?) ?? '',
      notes: (map['notes'] as String?) ?? '',
      status: (map['status'] as String?) ?? 'Scheduled',
      createdAt: created,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'bookingId': id,
      'userId': userId,
      'customerName': customerName,
      'phone': phone,
      'productName': productName,
      'issueType': issueType,
      'preferredDate': preferredDate,
      'address': address,
      'notes': notes,
      'status': status,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
