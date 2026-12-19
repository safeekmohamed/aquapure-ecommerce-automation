/// Application-wide constants for pricing, webhooks, payments, and maps.
class AppConstants {
  AppConstants._();

  static const String appName = 'AquaPure';
  static const String appTagline = 'Pure Water. Smart Living.';
  static const String adminEmail = 'admin@aquapure.com';

  // Dealer & Referral Rules
  static const double dealerDiscountRate = 0.30; // 30% lower wholesale price
  static const int dealerMinBulkQty = 5;
  static const double signupBonusAmount = 150.0;
  static const double referralRewardAmount = 250.0;
  static const double gstRate = 0.18;

  // Razorpay Configuration
  static const String razorpayKeyId = 'rzp_test_UDeFMXWFp4Kmwt';
  static const String razorpayTestKey = razorpayKeyId;

  // OpenStreetMap / Geoapify Tile Configuration
  // Uses OSM standard tiles by default; set geoapifyApiKey to switch to Geoapify tiles.
  static const String geoapifyApiKey = '';
  static const String osmTileUrl =
      'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  static String get mapTileUrl => geoapifyApiKey.isNotEmpty
      ? 'https://maps.geoapify.com/v1/tile/osm-bright/{z}/{x}/{y}.png?apiKey=$geoapifyApiKey'
      : osmTileUrl;

  // Default map pin (Bengaluru, India)
  static const double defaultLat = 12.9716;
  static const double defaultLng = 77.5946;

  // EmailJS Webhook Configuration
  static const String emailJsEndpoint =
      'https://api.emailjs.com/api/v1.0/email/send';
  static const String emailJsServiceId = 'service_5ap50ul';
  static const String emailJsTemplateId = 'template_5ewfejw';
  static const String emailJsPublicKey = 'BTOIpCM2pbqFw8gx-';
  static const String emailJsAccessToken = 'PldSBfidApfULmsVQ6fOS';

  // Fast2SMS Quick SMS API Configuration
  static const String fast2SmsEndpoint = 'https://www.fast2sms.com/dev/bulkV2';
  static const String fast2SmsApiKey =
      '4jTWx4fK6KJSVQUPqWhFll1WEoDsIUjOCaEeesFaEWIyv6G3qb4OVZzxKdqHndo5mfMXtbDYA8PNf0uS';

  // TextBee SMS Gateway Configuration (legacy fallback reference)
  static const String textBeeBaseUrl = 'https://api.textbee.dev/api/v1';
  static const String textBeeDeviceId = 'PASTE_DEVICE_ID';
  static const String textBeeApiKey = 'txb_sH28LqqFeiPYjpYiVzi0qBxOFtd5Id6I';

  // Firestore Collections
  static const String usersCollection = 'users';
  static const String productsCollection = 'products';
  static const String ordersCollection = 'orders';
  static const String serviceBookingsCollection = 'service_bookings';
}
