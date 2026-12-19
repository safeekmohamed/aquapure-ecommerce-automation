import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/constants/app_constants.dart';

enum UserRole {
  customer,
  dealer,
  admin;

  String get value => name;

  String get label {
    switch (this) {
      case UserRole.dealer:
        return 'Dealer';
      case UserRole.admin:
        return 'Admin';
      case UserRole.customer:
        return 'Customer';
    }
  }

  static UserRole fromString(String? raw) {
    switch (raw) {
      case 'dealer':
        return UserRole.dealer;
      case 'admin':
        return UserRole.admin;
      default:
        return UserRole.customer;
    }
  }
}

/// Authenticated AquaPure user profile stored in Firestore `users/{uid}`.
class AppUser {
  final String uid;
  final String name;
  final String email;
  final String phone;
  final UserRole role;
  final bool isApproved;
  final String referralCode;
  final String? referredBy;
  final String? shopName;
  final String? gstin;
  final double bonusBalance;
  final DateTime createdAt;

  const AppUser({
    required this.uid,
    required this.name,
    required this.email,
    required this.phone,
    required this.role,
    required this.isApproved,
    required this.referralCode,
    this.referredBy,
    this.shopName,
    this.gstin,
    required this.bonusBalance,
    required this.createdAt,
  });

  bool get isDealer => role == UserRole.dealer;
  bool get isAdmin =>
      role == UserRole.admin ||
      email.trim().toLowerCase() == AppConstants.adminEmail;
  bool get isApprovedDealer => isDealer && isApproved;
  bool get isPendingDealer => isDealer && !isApproved;

  factory AppUser.fromMap(Map<String, dynamic> map, String uid) {
    final ts = map['createdAt'];
    DateTime created;
    if (ts is Timestamp) {
      created = ts.toDate();
    } else if (ts is String) {
      created = DateTime.tryParse(ts) ?? DateTime.now();
    } else {
      created = DateTime.now();
    }

    final parsedRole = UserRole.fromString(map['role'] as String?);
    final approved = (map['dealerApproved'] as bool?) ??
        (map['isApproved'] as bool?) ??
        (parsedRole != UserRole.dealer);

    return AppUser(
      uid: uid,
      name: (map['name'] as String?) ?? 'AquaPure User',
      email: (map['email'] as String?) ?? '',
      phone: (map['phone'] as String?) ?? '',
      role: parsedRole,
      isApproved: approved,
      referralCode: (map['referralCode'] as String?) ?? 'AQUA-000000',
      referredBy: map['referredBy'] as String?,
      shopName: map['shopName'] as String?,
      gstin: map['gstin'] as String?,
      bonusBalance: ((map['bonusBalance'] as num?) ?? 0).toDouble(),
      createdAt: created,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'email': email,
      'phone': phone,
      'role': role.value,
      'isApproved': isApproved,
      'dealerApproved': isApproved,
      'referralCode': referralCode,
      'referredBy': referredBy,
      if (shopName != null && shopName!.trim().isNotEmpty)
        'shopName': shopName!.trim(),
      if (gstin != null && gstin!.trim().isNotEmpty) 'gstin': gstin!.trim(),
      'bonusBalance': bonusBalance,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
